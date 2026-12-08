import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb;

import '../services/registration_auth_service.dart';
import '../models/college_registration.dart';
import '../models/registration_status.dart';

abstract class CollegeRegistrationRepository {
  Future<CollegeRegistration?> getActiveRegistration();
  Future<CollegeRegistration> createDraft();
  Future<void> saveStep(CollegeRegistration registration);
  Future<void> submitRegistration(String requestId);
  Future<void> logAuditAction(
      String requestId,
      String action,
      String fromStatus,
      String toStatus, [
        Map<String, dynamic>? metadata,
      ]);
  Future<bool> checkDomainExists(String officialDomain, String currentRequestId);
}

class FirestoreCollegeRegistrationRepository
    implements CollegeRegistrationRepository {
  final FirebaseFirestore _firestore;
  final fb.FirebaseAuth _auth;
  final RegistrationAuthService _authService;

  /// In-flight lock preventing concurrent calls (e.g., rapid double-taps)
  /// from creating duplicate draft documents.
  Completer<CollegeRegistration>? _inFlightDraftCreation;

  FirestoreCollegeRegistrationRepository({
    FirebaseFirestore? firestore,
    fb.FirebaseAuth? auth,
    RegistrationAuthService? authService,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? fb.FirebaseAuth.instance,
        _authService = authService ?? RegistrationAuthService();

  String get _currentUid {
    final user = _auth.currentUser;
    if (user == null || user.isAnonymous) {
      throw Exception('Security Error: No active non-anonymous authenticated session.');
    }
    return user.uid;
  }

  /// Generates a deterministic, human-readable Registration ID per applicant
  /// (e.g., UT-REG-2026-A1B2C3) so retries after network timeouts target the
  /// exact same document ID instead of creating duplicate drafts.
  String _generateDeterministicRequestId(String uid, [int attemptVersion = 1]) {
    final year = DateTime.now().year;
    final cleanUid = uid.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '').toUpperCase();
    final uidSegment = cleanUid.length >= 6
        ? cleanUid.substring(0, 6)
        : cleanUid.padRight(6, '0');

    if (attemptVersion <= 1) {
      return 'UT-REG-$year-$uidSegment';
    }
    return 'UT-REG-$year-$uidSegment-V$attemptVersion';
  }

  @override
  Future<CollegeRegistration?> getActiveRegistration() async {
    final user = await _authService.ensureActiveSession();

    QuerySnapshot<Map<String, dynamic>> snapshot;
    try {
      // Allow Firebase SDK to handle network state natively (uses cache if offline)
      snapshot = await _firestore
          .collection('college_registration_requests')
          .where('applicantUid', isEqualTo: user.uid)
          .get(const GetOptions(source: Source.server));
    } catch (_) {
      // Fallback to default source if offline/timeout after uncertain network state
      snapshot = await _firestore
          .collection('college_registration_requests')
          .where('applicantUid', isEqualTo: user.uid)
          .get();
    }

    if (snapshot.docs.isEmpty) return null;

    final docs = snapshot.docs.toList();
    docs.sort((a, b) {
      final aData = a.data();
      final bData = b.data();
      DateTime parseTime(dynamic val) {
        if (val == null) return DateTime.fromMillisecondsSinceEpoch(0);
        if (val is Timestamp) return val.toDate();
        if (val is int) return DateTime.fromMillisecondsSinceEpoch(val);
        return DateTime.fromMillisecondsSinceEpoch(0);
      }

      final DateTime aTime = parseTime(aData['updatedAt'] ?? aData['updated_at']);
      final DateTime bTime = parseTime(bData['updatedAt'] ?? bData['updated_at']);
      return bTime.compareTo(aTime);
    });

    return CollegeRegistration.fromMap(
      docs.first.data(),
      docs.first.id,
    );
  }

  @override
  Future<CollegeRegistration> createDraft() async {
    // 1. Coalesce concurrent draft-creation calls from rapid taps
    if (_inFlightDraftCreation != null) {
      return _inFlightDraftCreation!.future;
    }

    final completer = Completer<CollegeRegistration>();
    _inFlightDraftCreation = completer;

    try {
      final user = await _authService.ensureActiveSession();
      final uid = user.uid;

      // 2. Check authoritative server state for an existing non-terminal draft
      final existingRegistration = await getActiveRegistration();
      if (existingRegistration != null && !existingRegistration.status.isTerminal) {
        completer.complete(existingRegistration);
        return existingRegistration;
      }

      // 3. Determine stable deterministic ID (increment version only if a prior
      // terminal/rejected application already used the base ID)
      int version = 1;
      String requestId = _generateDeterministicRequestId(uid, version);
      while (existingRegistration != null &&
          existingRegistration.requestId == requestId &&
          existingRegistration.status.isTerminal) {
        version++;
        requestId = _generateDeterministicRequestId(uid, version);
      }

      final docRef =
      _firestore.collection('college_registration_requests').doc(requestId);

      // 4. Verify document does not belong to another user or already exist
      final existingDoc = await docRef.get();
      if (existingDoc.exists && existingDoc.data() != null) {
        final data = existingDoc.data()!;
        if (data['applicantUid'] == uid) {
          final restored = CollegeRegistration.fromMap(data, existingDoc.id);
          if (!restored.status.isTerminal) {
            completer.complete(restored);
            return restored;
          }
        } else {
          // Collision safeguard: append UID suffix
          requestId = '$requestId-${uid.substring(uid.length - 4).toUpperCase()}';
        }
      }

      final finalDocRef =
      _firestore.collection('college_registration_requests').doc(requestId);

      final draft = CollegeRegistration.newDraft(
        requestId: requestId,
        applicantUid: uid,
      );

      final data = draft.toMap();
      data['createdAt'] = FieldValue.serverTimestamp();
      data['updatedAt'] = FieldValue.serverTimestamp();

      await finalDocRef.set(data);
      await logAuditAction(
        requestId,
        'registration_created',
        'none',
        RegistrationStatus.draft.value,
      );

      completer.complete(draft);
      return draft;
    } catch (e, st) {
      completer.completeError(e, st);
      rethrow;
    } finally {
      _inFlightDraftCreation = null;
    }
  }

  @override
  Future<void> saveStep(CollegeRegistration registration) async {
    final user = await _authService.ensureActiveSession();
    final uid = user.uid;

    // Force the applicantUid to match the current authenticated user's UID
    final securedRegistration = registration.copyWith(applicantUid: uid);

    final docRef = _firestore
        .collection('college_registration_requests')
        .doc(securedRegistration.requestId);

    final updateData = securedRegistration.toMap();

    // Server timestamps & cleanups
    updateData['updatedAt'] = FieldValue.serverTimestamp();
    updateData.remove('createdAt');

    // Completely strip review and status modification fields so Firestore rules allow client writes
    updateData.remove('review');

    await docRef.set(updateData, SetOptions(merge: true));
  }

  @override
  Future<void> submitRegistration(String requestId) async {
    final uid = _currentUid;
    final regRef =
    _firestore.collection('college_registration_requests').doc(requestId);

    final snapshotPre = await regRef.get();
    if (!snapshotPre.exists) {
      throw Exception('Registration request does not exist.');
    }
    final preData = snapshotPre.data()!;
    if (preData['applicantUid'] != uid) {
      throw Exception('Security Error: Ownership mismatch during submission.');
    }

    // Idempotent check: if already submitted on a previous timed-out attempt, succeed cleanly
    final preStatus = RegistrationStatus.fromString(preData['status'] as String?);
    if (preStatus == RegistrationStatus.submitted ||
        preStatus == RegistrationStatus.resubmitted) {
      return;
    }

    final institutionMap = preData['institution'] as Map? ?? {};
    final officialDomain =
    (institutionMap['officialDomain'] as String? ?? '').trim().toLowerCase();

    if (officialDomain.isNotEmpty) {
      final domainDoc = await _firestore
          .collection('registered_domains')
          .doc(officialDomain)
          .get();
      if (domainDoc.exists) {
        final ownerRequestId = domainDoc.data()?['requestId'] as String?;
        if (ownerRequestId != requestId) {
          throw Exception(
            'Domain uniqueness violation: "@$officialDomain" is already registered or pending.',
          );
        }
      }
    }

    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(regRef);
      if (!snapshot.exists) {
        throw Exception('Registration request does not exist.');
      }

      final data = snapshot.data()!;
      if (data['applicantUid'] != uid) {
        throw Exception('Security Error: Ownership mismatch during submission.');
      }

      final currentStatus =
      RegistrationStatus.fromString(data['status'] as String?);
      if (currentStatus == RegistrationStatus.submitted ||
          currentStatus == RegistrationStatus.resubmitted) {
        return;
      }
      if (!currentStatus.isEditable) {
        throw Exception('Registration cannot be submitted from its current state.');
      }

      final isResubmission =
          currentStatus == RegistrationStatus.additionalInformationRequired;
      final newStatus = isResubmission
          ? RegistrationStatus.resubmitted.value
          : RegistrationStatus.submitted.value;

      if (officialDomain.isNotEmpty) {
        final domainRef =
        _firestore.collection('registered_domains').doc(officialDomain);
        final domainSnapshot = await transaction.get(domainRef);
        if (domainSnapshot.exists) {
          final existingRequestId = domainSnapshot.data()?['requestId'];
          if (existingRequestId != requestId) {
            throw Exception(
              'Domain uniqueness violation: "@$officialDomain" is already registered or pending.',
            );
          }
        }

        transaction.set(domainRef, {
          'requestId': requestId,
          'reservedBy': uid,
          'reservedAt': FieldValue.serverTimestamp(),
        });
      }

      transaction.update(regRef, {
        'status': newStatus,
        'currentStep': 8,
        'updatedAt': FieldValue.serverTimestamp(),
        'review.submittedAt': FieldValue.serverTimestamp(),
      });

      final auditRef = regRef.collection('audit_logs').doc();
      transaction.set(auditRef, {
        'action': isResubmission
            ? 'registration_resubmitted'
            : 'registration_submitted',
        'from': currentStatus.value,
        'to': newStatus,
        'performedBy': uid,
        'timestamp': FieldValue.serverTimestamp(),
      });
    });
  }

  @override
  Future<void> logAuditAction(
      String requestId,
      String action,
      String fromStatus,
      String toStatus, [
        Map<String, dynamic>? metadata,
      ]) async {
    final uid = _auth.currentUser?.uid ?? 'system';
    final auditRef = _firestore
        .collection('college_registration_requests')
        .doc(requestId)
        .collection('audit_logs')
        .doc();

    await auditRef.set({
      'action': action,
      'from': fromStatus,
      'to': toStatus,
      'performedBy': uid,
      'metadata': metadata ?? {},
      'timestamp': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<bool> checkDomainExists(
      String officialDomain, String currentRequestId) async {
    final cleanDomain = officialDomain.trim().toLowerCase();
    if (cleanDomain.isEmpty) return false;

    final domainDoc = await _firestore
        .collection('registered_domains')
        .doc(cleanDomain)
        .get();

    if (domainDoc.exists) {
      final ownerRequestId = domainDoc.data()?['requestId'] as String?;
      return ownerRequestId != currentRequestId;
    }
    return false;
  }
}