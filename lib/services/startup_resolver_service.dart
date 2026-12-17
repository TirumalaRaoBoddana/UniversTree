import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../routing/app_routes.dart';
import '../models/registration_status.dart';
import 'draft_service.dart';

enum StartupDestination {
  welcome,
  studentHome,
  facultyHome,
  facultyPending,
  collegeAdminOnboarding,
  collegeRegistration,
  collegePending,
  collegeRejected,
  collegeAccountSetup,
  collegeAdminDashboard,
  onboarding,
  suspended,
  error,
}

class StartupResolverService {
  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  StartupResolverService({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
  })  : _auth = auth ?? FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance;

  Future<StartupDestination> resolveStartupDestination() async {
    try {
      final currentUser = _auth.currentUser;
      if (currentUser == null || currentUser.isAnonymous) {
        return StartupDestination.welcome;
      }

      // 1. Hard Security Guard: Reject Platform Admins from the main client
      try {
        final idTokenResult = await currentUser.getIdTokenResult(true);
        final claims = idTokenResult.claims ?? {};
        final roleClaim = claims['role'] as String?;
        final isPlatformAdminClaim = claims['platformAdmin'] == true;

        if (roleClaim == 'platform_admin' ||
            roleClaim == 'super_admin' ||
            isPlatformAdminClaim) {
          await _auth.signOut();
          return StartupDestination.welcome;
        }
      } catch (e) {
        // Do not swallow network errors. If we can't verify the token,
        // halt the launch and show the error screen so the user can securely retry.
        return StartupDestination.error;
      }

      // 2. Retrieve authoritative user profile from Firestore with timeout
      DocumentSnapshot userDoc;
      try {
        userDoc = await _firestore
            .collection('users')
            .doc(currentUser.uid)
            .get()
            .timeout(const Duration(seconds: 6));
      } catch (_) {
        return StartupDestination.error;
      }

      if (!userDoc.exists || userDoc.data() == null) {
        return await _resolveCollegeRegistrationState(currentUser);
      }

      final userData = userDoc.data() as Map<String, dynamic>;
      final verificationStatus =
      (userData['verification_status'] as String? ?? 'verified')
          .toLowerCase();
      final role = (userData['role'] as String? ?? 'student').toLowerCase();

      // 3. Check account suspension or disablement
      if (verificationStatus == 'suspended' ||
          verificationStatus == 'disabled') {
        return StartupDestination.suspended;
      }

      // 4. Role-based resolution
      if (role == 'student') {
        if (verificationStatus == 'pending') {
          return StartupDestination.onboarding;
        }
        return StartupDestination.studentHome;
      }

      if (role == 'faculty') {
        if (verificationStatus == 'pending') {
          return StartupDestination.facultyPending;
        }
        return StartupDestination.facultyHome;
      }

      if (role == 'college_admin') {
        if (verificationStatus == 'verified') {
          final collegeId = (userData['college_id'] as String?)?.isNotEmpty == true ? userData['college_id'] as String : userData['tenant_id'] as String?;
          if (collegeId != null && collegeId.isNotEmpty) {
            try {
              final collegeDoc = await _firestore.collection('colleges').doc(collegeId).get();
              if (collegeDoc.exists && collegeDoc.data() != null) {
                final setupCompleted = collegeDoc.data()?['setup_completed'] == true;
                if (!setupCompleted) {
                  return StartupDestination.collegeAccountSetup;
                }
                return StartupDestination.collegeAdminDashboard;
              } else {
                // College record in /colleges/{collegeId} does not exist -> Redirect to Campus Hierarchy Designer
                return StartupDestination.collegeAccountSetup;
              }
            } catch (_) {
              return StartupDestination.collegeAccountSetup;
            }
          }
          return await _resolveCollegeRegistrationState(currentUser);
        }
        return await _resolveCollegeRegistrationState(currentUser);
      }

      // Fallback security catch if role somehow bypasses the claim check
      if (role == 'platform_admin' || role == 'super_admin') {
        await _auth.signOut();
        return StartupDestination.welcome;
      }

      return StartupDestination.welcome;
    } catch (_) {
      return StartupDestination.error;
    }
  }

  Future<StartupDestination> _resolveCollegeRegistrationState(
      User currentUser) async {
    final uid = currentUser.uid;

    bool hasValidPhoneDigits(dynamic value) {
      if (value is! String) return false;
      return value.replaceAll(RegExp(r'[^0-9]'), '').length >= 7;
    }

    // Check Firebase Auth & local DraftService for phone verification status (must include actual digits)
    final hasFirebasePhone = hasValidPhoneDigits(currentUser.phoneNumber);
    final localSession = await DraftService.loadDraft();
    final hasLocalVerifiedPhone = localSession != null &&
        localSession['uid'] == uid &&
        localSession['phoneVerified'] == true &&
        hasValidPhoneDigits(localSession['phoneNumber']);

    try {
      // Query by applicantUid only to prevent missing composite index errors
      final regQuery = await _firestore
          .collection('college_registration_requests')
          .where('applicantUid', isEqualTo: uid)
          .get()
          .timeout(const Duration(seconds: 5));

      if (regQuery.docs.isEmpty) {
        // If the user hasn't verified their phone yet, route to Onboarding (Phone Step)
        if (!hasFirebasePhone && !hasLocalVerifiedPhone) {
          return StartupDestination.collegeAdminOnboarding;
        }
        return StartupDestination.collegeRegistration;
      }

      // Sort locally by updatedAt descending to pick the most recent record
      final docs = regQuery.docs.toList();
      docs.sort((a, b) {
        final aData = a.data();
        final bData = b.data();
        DateTime parseTime(dynamic val) {
          if (val == null) return DateTime.fromMillisecondsSinceEpoch(0);
          if (val is Timestamp) return val.toDate();
          if (val is int) return DateTime.fromMillisecondsSinceEpoch(val);
          return DateTime.fromMillisecondsSinceEpoch(0);
        }

        final aTime = parseTime(aData['updatedAt'] ?? aData['updated_at']);
        final bTime = parseTime(bData['updatedAt'] ?? bData['updated_at']);
        return bTime.compareTo(aTime);
      });

      final regData = docs.first.data();
      final statusStr = regData['status'] as String? ?? 'draft';
      final status = RegistrationStatus.fromString(statusStr);

      if (status == RegistrationStatus.approved) {
        // Verify if campus hierarchy setup is already complete using the authoritative collegeId
        try {
          String? collegeId = (regData['collegeId'] as String?)?.trim();
          if (collegeId == null || collegeId.isEmpty) {
            final domain = (regData['institution']?['officialDomain'] as String?)?.trim().toLowerCase();
            if (domain != null && domain.isNotEmpty) {
              collegeId = domain.replaceAll('.', '_');
            }
          }
          if (collegeId != null && collegeId.isNotEmpty) {
            final collegeDoc = await _firestore.collection('colleges').doc(collegeId).get();
            if (collegeDoc.exists && collegeDoc.data()?['setup_completed'] == true) {
              return StartupDestination.collegeAdminDashboard;
            }
          }
        } catch (_) {}
        return StartupDestination.collegeAccountSetup;
      }

      if (status == RegistrationStatus.suspended) {
        return StartupDestination.suspended;
      }

      // Verify that phone verification was completed on the draft
      final repMap = regData['representative'] as Map? ?? {};
      final verifMap = regData['verification'] as Map? ?? {};
      final phoneVerifMap = verifMap['phone'] as Map? ?? {};
      final isPhoneVerifiedInDoc = ((repMap['phoneVerified'] == true) ||
              (phoneVerifMap['verified'] == true)) &&
          hasValidPhoneDigits(repMap['phoneNumber'] ?? repMap['phone_number']);

      if (!hasFirebasePhone && !hasLocalVerifiedPhone && !isPhoneVerifiedInDoc) {
        return StartupDestination.collegeAdminOnboarding;
      }

      // Route draft, editable, submitted, resubmitted, underReview, AND rejected
      // directly to CollegeRegistrationScreen so _ApplicationTrackingView renders
      // the rejection reason and "Start New Application" action seamlessly.
      return StartupDestination.collegeRegistration;
    } catch (_) {
      if (!hasFirebasePhone && !hasLocalVerifiedPhone) {
        return StartupDestination.collegeAdminOnboarding;
      }
      return StartupDestination.collegeRegistration;
    }
  }

  static String routeForDestination(StartupDestination destination) {
    switch (destination) {
      case StartupDestination.welcome:
        return AppRoutes.welcome;
      case StartupDestination.studentHome:
      case StartupDestination.facultyHome:
        return AppRoutes.home;
      case StartupDestination.facultyPending:
        return AppRoutes.facultyVerificationPending;
      case StartupDestination.collegeAdminOnboarding:
        return AppRoutes.collegeAdminOnboarding;
      case StartupDestination.collegeRegistration:
      case StartupDestination.collegePending:
      case StartupDestination.collegeRejected:
        return AppRoutes.collegeRegister;
      case StartupDestination.collegeAccountSetup:
        return AppRoutes.institutionSetup;
      case StartupDestination.collegeAdminDashboard:
        return AppRoutes.collegeAdminDashboard;
      case StartupDestination.onboarding:
        return AppRoutes.studentOnboarding;
      case StartupDestination.suspended:
        return AppRoutes.accountSuspended;
      case StartupDestination.error:
        return AppRoutes.welcome;
    }
  }
}