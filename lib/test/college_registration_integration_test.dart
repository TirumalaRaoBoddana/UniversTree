import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:universtree/features/college_registration/controllers/college_registration_controller.dart';
import 'package:universtree/models/college_registration.dart';
import 'package:universtree/models/registration_status.dart';
import 'package:universtree/models/representative.dart';
import 'package:universtree/repositories/college_registration_repository.dart';
import 'package:universtree/services/registration_auth_service.dart';
import 'package:universtree/services/verification_service.dart';

class FakeUser extends Fake implements fb.User {
  @override
  final String uid;
  @override
  final String? email;
  @override
  final String? phoneNumber;
  @override
  final bool isAnonymous;
  @override
  final bool emailVerified;

  FakeUser({
    required this.uid,
    this.email = 'registrar@ceg.annauniv.edu',
    this.phoneNumber = '+919876543210',
    this.isAnonymous = false,
    this.emailVerified = true,
  });
}

class FakeRegistrationAuthService extends Fake
    implements RegistrationAuthService {
  fb.User? activeUser;
  int anonymousSignInCalls = 0;

  FakeRegistrationAuthService({this.activeUser});

  @override
  bool get isAnonymous => activeUser?.isAnonymous ?? false;

  @override
  String? get currentUid => activeUser?.uid;

  @override
  Future<fb.User> ensureActiveSession() async {
    if (activeUser == null || activeUser!.isAnonymous) {
      throw Exception(
        'Security session expired or not yet established. Please authenticate with your official email and password first.',
      );
    }
    return activeUser!;
  }
}

class InMemoryCollegeRegistrationRepository
    implements CollegeRegistrationRepository {
  final FakeRegistrationAuthService authService;
  final Map<String, CollegeRegistration> store = {};
  int createDraftCallCount = 0;
  int saveStepCallCount = 0;
  bool shouldFailNextWrite = false;
  bool shouldTimeoutNextWrite = false;

  InMemoryCollegeRegistrationRepository({required this.authService});

  @override
  Future<CollegeRegistration?> getActiveRegistration() async {
    final user = await authService.ensureActiveSession();
    final matches =
    store.values.where((r) => r.applicantUid == user.uid).toList();
    if (matches.isEmpty) return null;
    matches.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return matches.first;
  }

  @override
  Future<CollegeRegistration> createDraft() async {
    createDraftCallCount++;
    final user = await authService.ensureActiveSession();
    final existing = await getActiveRegistration();
    if (existing != null && !existing.status.isTerminal) {
      return existing;
    }
    final reqId = 'UT-REG-2026-${user.uid.substring(0, 6).toUpperCase()}';
    final draft = CollegeRegistration.newDraft(
      requestId: reqId,
      applicantUid: user.uid,
    );
    store[reqId] = draft;
    return draft;
  }

  @override
  Future<void> saveStep(CollegeRegistration registration) async {
    saveStepCallCount++;
    final user = await authService.ensureActiveSession();
    if (registration.applicantUid != user.uid) {
      throw Exception(
        'Security Error: Unauthorized attempt to modify a registration belonging to another user.',
      );
    }
    if (registration.status == RegistrationStatus.approved) {
      throw Exception(
        'Security Error: Unauthorized registration status transition.',
      );
    }
    if (shouldFailNextWrite) {
      shouldFailNextWrite = false;
      throw Exception('Simulated Firestore write rejection');
    }
    if (shouldTimeoutNextWrite) {
      shouldTimeoutNextWrite = false;
      store[registration.requestId] = registration;
      throw TimeoutException('Simulated network timeout');
    }
    store[registration.requestId] = registration;
  }

  @override
  Future<void> submitRegistration(String requestId) async {
    final user = await authService.ensureActiveSession();
    final existing = store[requestId];
    if (existing == null || existing.applicantUid != user.uid) {
      throw Exception('Security Error: Ownership mismatch during submission.');
    }
    store[requestId] = existing.copyWith(
      status: RegistrationStatus.submitted,
      currentStep: 8,
    );
  }

  @override
  Future<bool> checkDomainExists(
      String officialDomain, String currentRequestId) async {
    return store.values.any((r) =>
    r.institution.officialDomain == officialDomain &&
        r.requestId != currentRequestId);
  }

  @override
  Future<void> logAuditAction(
      String requestId,
      String action,
      String fromStatus,
      String toStatus, [
        Map<String, dynamic>? metadata,
      ]) async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Firestore College Registration Integration Tests', () {
    late FakeRegistrationAuthService authService;
    late InMemoryCollegeRegistrationRepository repository;
    late EmailVerificationService emailService;
    late PhoneVerificationService phoneService;

    setUp(() {
      authService = FakeRegistrationAuthService(
        activeUser: FakeUser(uid: 'admin_uid_123456'),
      );
      repository =
          InMemoryCollegeRegistrationRepository(authService: authService);
      emailService = EmailVerificationService(registrationAuth: authService)
        ..markEmailPreVerified('registrar@ceg.annauniv.edu');
      phoneService = PhoneVerificationService(registrationAuth: authService)
        ..markPhonePreVerified('+91 9876543210');
    });

    test('1. Anonymous users are rejected and no draft is created on screen open', () async {
      authService.activeUser = FakeUser(uid: 'anon_123', isAnonymous: true);
      final controller = CollegeRegistrationController(
        repository: repository,
        authService: authService,
        emailService: emailService,
        phoneService: phoneService,
      );
      await Future.delayed(const Duration(milliseconds: 50));

      expect(repository.createDraftCallCount, equals(0));
      expect(repository.store.isEmpty, isTrue);
      expect(controller.errorMessage, isNotNull);
    });

    test('2. Opening CollegeRegistrationScreen does NOT create a Firestore document until Representative step is saved', () async {
      final controller = CollegeRegistrationController(
        repository: repository,
        authService: authService,
        emailService: emailService,
        phoneService: phoneService,
      );
      await Future.delayed(const Duration(milliseconds: 50));

      expect(controller.currentStep, equals(0));
      expect(controller.isPersistedInFirestore, isFalse);
      expect(repository.store.isEmpty, isTrue);

      final invalidProceed = await controller.nextStep();
      expect(invalidProceed, isFalse);
      expect(controller.currentStep, equals(0));
      expect(repository.store.isEmpty, isTrue);

      controller.nameController.text = 'Dr. K. Vignesh';
      controller.designationController.text = 'Registrar';
      final validProceed = await controller.nextStep();

      expect(validProceed, isTrue);
      expect(controller.isPersistedInFirestore, isTrue);
      expect(controller.currentStep, equals(1));
      expect(repository.store.length, equals(1));

      final savedDoc = repository.store.values.first;
      expect(savedDoc.applicantUid, equals('admin_uid_123456'));
      expect(savedDoc.representative.fullName, equals('Dr. K. Vignesh'));
      expect(savedDoc.representative.designation, equals('Registrar'));
      expect(savedDoc.representative.emailVerified, isTrue);
      expect(savedDoc.representative.phoneVerified, isTrue);
    });

    test('3. Rapid repeated taps do not create duplicate registration documents', () async {
      final controller = CollegeRegistrationController(
        repository: repository,
        authService: authService,
        emailService: emailService,
        phoneService: phoneService,
      );
      await Future.delayed(const Duration(milliseconds: 50));

      controller.nameController.text = 'Dr. K. Vignesh';
      controller.designationController.text = 'Registrar';

      final results = await Future.wait([
        controller.nextStep(),
        controller.nextStep(),
        controller.nextStep(),
      ]);

      expect(results.where((r) => r).length, equals(1));
      expect(repository.store.length, equals(1));
      expect(controller.currentStep, equals(1));
    });

    test('4. Failed Firestore write prevents step navigation and allows clean retry; timeout reconciles server state', () async {
      final controller = CollegeRegistrationController(
        repository: repository,
        authService: authService,
        emailService: emailService,
        phoneService: phoneService,
      );
      await Future.delayed(const Duration(milliseconds: 50));

      controller.nameController.text = 'Dr. K. Vignesh';
      controller.designationController.text = 'Registrar';

      repository.shouldFailNextWrite = true;
      final failedAttempt = await controller.nextStep();
      expect(failedAttempt, isFalse);
      expect(controller.currentStep, equals(0));
      expect(controller.errorMessage, isNotNull);

      repository.shouldTimeoutNextWrite = true;
      final timeoutReconciled = await controller.nextStep();
      expect(timeoutReconciled, isTrue);
      expect(controller.currentStep, equals(1));
      expect(repository.store.length, equals(1));
    });

    test('5. Existing draft is resumed across all 7 steps and protected against cross-user access or self-approval', () async {
      final existing = CollegeRegistration.newDraft(
        requestId: 'UT-REG-2026-ADMIN_',
        applicantUid: 'admin_uid_123456',
      ).copyWith(
        currentStep: 4,
        status: RegistrationStatus.institutionDetails,
        representative: const Representative(
          fullName: 'Dr. K. Vignesh',
          designation: 'Registrar',
          email: 'registrar@ceg.annauniv.edu',
          emailVerified: true,
          phoneNumber: '+91 9876543210',
          phoneVerified: true,
        ),
      );
      repository.store[existing.requestId] = existing;

      final controller = CollegeRegistrationController(
        repository: repository,
        authService: authService,
        emailService: emailService,
        phoneService: phoneService,
      );
      await Future.delayed(const Duration(milliseconds: 50));

      expect(controller.isPersistedInFirestore, isTrue);
      expect(controller.currentStep, equals(3));
      expect(controller.nameController.text, equals('Dr. K. Vignesh'));

      authService.activeUser = FakeUser(uid: 'other_user_999999');
      expect(
            () => repository.saveStep(existing),
        throwsA(isA<Exception>()),
      );

      authService.activeUser = FakeUser(uid: 'admin_uid_123456');
      expect(
            () => repository.saveStep(
          existing.copyWith(status: RegistrationStatus.approved),
        ),
        throwsA(isA<Exception>()),
      );
    });
  });
}