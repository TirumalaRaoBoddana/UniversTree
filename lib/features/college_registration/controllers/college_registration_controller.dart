import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../../routing/app_routes.dart';
import '../../../models/college_registration.dart';
import '../../../models/registration_status.dart';
import '../../../models/representative.dart';
import '../../../models/institution_details.dart';
import '../../../models/institution_location.dart';
import '../../../models/registration_document.dart';
import '../../../models/institution_website.dart';
import '../../../models/verification_state.dart';

import '../../../repositories/college_registration_repository.dart';
import '../../../services/verification_service.dart';
import '../../../services/registration_auth_service.dart';
import '../../../services/institution_location_service.dart';
import '../../../services/document_upload_service.dart';
import '../../../services/draft_service.dart';
import '../../../core/validators/website_validator.dart';
import '../../../core/validators/email_domain_validator.dart';

enum DomainMatchStatus { exact, subdomainMatch, mismatch, unknown }

extension DomainMatchStatusExtension on DomainMatchStatus {
  static DomainMatchStatus evaluate(String emailDomain, String webDomain) {
    final cleanEmail = emailDomain.trim().toLowerCase();
    final cleanWeb = webDomain.trim().toLowerCase();

    if (cleanEmail.isEmpty || cleanWeb.isEmpty) return DomainMatchStatus.unknown;
    if (cleanEmail == cleanWeb) return DomainMatchStatus.exact;
    if (cleanEmail.endsWith('.$cleanWeb') || cleanWeb.endsWith('.$cleanEmail')) {
      return DomainMatchStatus.subdomainMatch;
    }
    return DomainMatchStatus.mismatch;
  }
}

class CollegeRegistrationController extends ChangeNotifier {
  final CollegeRegistrationRepository _repository;
  final EmailVerificationService _emailService;
  final PhoneVerificationService _phoneService;
  final RegistrationAuthService _authService;
  final InstitutionLocationService _locationService;
  final DocumentUploadService _uploadService;

  CollegeRegistration? _activeRegistration;
  bool _isPersistedInFirestore = false;
  bool _isSavingStep = false;
  bool needsPhoneInput = false;

  StreamSubscription<DocumentSnapshot>? _registrationSubscription;
  String? _listeningRequestId;
  String? _lastVerifiedDomain;
  Future<void> _backgroundPersistChain = Future.value();
  int? _inFlightTransitionStep;

  bool _isLoading = true;
  bool isFinalSubmitting = false;
  bool _isDisposed = false;

  String? _errorMessage;
  int _currentStep = 0;
  bool _isEditingResubmission = false;
  bool _isEditingFromReview = false;
  bool hasMadeCorrections = false;
  bool _isDomainAlreadyRegistered = false;

  final TextEditingController nameController = TextEditingController();
  final TextEditingController designationController = TextEditingController();
  final TextEditingController emailController = TextEditingController();
  final TextEditingController emailOtpController = TextEditingController();
  final TextEditingController countryCodeController = TextEditingController(text: '+91');
  final TextEditingController phoneController = TextEditingController();
  final TextEditingController phoneOtpController = TextEditingController();
  final TextEditingController instNameController = TextEditingController();
  final TextEditingController websiteController = TextEditingController();
  final TextEditingController locationSearchController = TextEditingController();

  final TextEditingController addressLine1Controller = TextEditingController();
  final TextEditingController addressLine2Controller = TextEditingController();
  final TextEditingController cityController = TextEditingController();
  final TextEditingController districtController = TextEditingController();
  final TextEditingController stateController = TextEditingController();
  final TextEditingController postalCodeController = TextEditingController();
  final TextEditingController countryController = TextEditingController(text: 'India');

  GoogleMapController? mapController;
  Set<Marker> mapMarkers = {};
  bool isManuallyEdited = false;

  String detectedDomain = '';
  InstitutionLocation? selectedLocation;
  List<InstitutionSearchResult> searchResults = [];
  bool isLocationLoading = false;
  Timer? _searchDebounce;

  Map<String, double> uploadProgress = {};

  String? nameError;
  String? designationError;
  String? emailError;
  String? phoneError;

  static const List<String> _blockedPersonalDomains = [
    'gmail.com', 'yahoo.com', 'hotmail.com', 'outlook.com',
    'icloud.com', 'aol.com', 'protonmail.com', 'ymail.com',
    'live.com', 'proton.me'
  ];

  final String? _initialPhoneNumber;
  final String? _initialEmail;

  CollegeRegistrationController({
    CollegeRegistrationRepository? repository,
    EmailVerificationService? emailService,
    PhoneVerificationService? phoneService,
    RegistrationAuthService? authService,
    InstitutionLocationService? locationService,
    DocumentUploadService? uploadService,
    String? initialPhoneNumber,
    String? initialEmail,
  })  : _repository = repository ?? FirestoreCollegeRegistrationRepository(),
        _emailService = emailService ?? EmailVerificationService(),
        _phoneService = phoneService ?? PhoneVerificationService(),
        _authService = authService ?? RegistrationAuthService(),
        _locationService = locationService ?? InstitutionLocationService(),
        _uploadService = uploadService ?? DocumentUploadService(),
        _initialPhoneNumber = initialPhoneNumber,
        _initialEmail = initialEmail {
    _initializeRegistration();
  }

  bool get isLoading => _isLoading || _isSavingStep;
  bool get isPersistedInFirestore => _isPersistedInFirestore;
  String? get errorMessage => _errorMessage;
  int get currentStep => _currentStep;
  bool get isAnonymousSession => _authService.isAnonymous;
  CollegeRegistration? get activeRegistration => _activeRegistration;
  bool get isEditingResubmission => _isEditingResubmission;
  bool get isEditingFromReview => _isEditingFromReview;
  bool get isDomainAlreadyRegistered => _isDomainAlreadyRegistered;

  bool get isSubmitted =>
      !_isEditingResubmission &&
          (_activeRegistration?.status.isUnderAdministrativeReview == true ||
              _activeRegistration?.status.isTerminal == true);

  bool get isEmailVerified =>
      (_activeRegistration?.representative.emailVerified ?? false) ||
          (_activeRegistration?.verification.email.verified ?? false) ||
          _emailService.isEmailVerified;

  bool get isPhoneVerified =>
      (_activeRegistration?.representative.phoneVerified ?? false) ||
          (_activeRegistration?.verification.phone.verified ?? false) ||
          _phoneService.isPhoneVerified;

  List<RegistrationDocument> get uploadedDocuments => _activeRegistration?.documents ?? [];

  List<InstitutionWebsite> get additionalWebsites =>
      _activeRegistration?.institution.websites.where((w) => !w.isPrimary).toList() ?? [];

  set currentStep(int step) {
    _currentStep = step.clamp(0, 4);
    if (!_isDisposed) notifyListeners();
  }

  set errorMessage(String? msg) {
    _errorMessage = msg;
    if (!_isDisposed) notifyListeners();
  }

  void _setLoading(bool loading) {
    _isLoading = loading;
    if (!_isDisposed) notifyListeners();
  }

  void _markAsCorrected() {
    final isResub = _activeRegistration?.status == RegistrationStatus.additionalInformationRequired || _isEditingResubmission;
    if (isResub && !hasMadeCorrections) {
      hasMadeCorrections = true;
      if (!_isDisposed) notifyListeners();
    }
  }

  void startEditingStep(int step) {
    final isResub = _activeRegistration?.status == RegistrationStatus.additionalInformationRequired || _isEditingResubmission;
    if (isResub) {
      _isEditingResubmission = true;
    }
    _isEditingFromReview = true;
    _currentStep = step.clamp(0, 4);
    if (!_isDisposed) notifyListeners();
  }

  Future<void> _initializeRegistration() async {
    _setLoading(true);
    try {
      final currentUser = await _authService.ensureActiveSession();
      final initResults = await Future.wait<dynamic>([
        _repository.getActiveRegistration(),
        DraftService.loadDraft(),
      ]);
      final existingDraft = initResults[0] as CollegeRegistration?;
      final localOnboarding = initResults[1] as Map<String, dynamic>?;
      final bool hasLocalOnboardingForUser = localOnboarding != null && localOnboarding['uid'] == currentUser.uid;

      String pickBestPhone(List<String?> candidates) {
        for (final c in candidates) {
          final trimmed = (c ?? '').trim();
          final digits = trimmed.replaceAll(RegExp(r'[^0-9]'), '');
          if (digits.length >= 7) return trimmed;
        }
        return '';
      }

      final fallbackPhone = pickBestPhone([
        _initialPhoneNumber,
        currentUser.phoneNumber,
        hasLocalOnboardingForUser ? localOnboarding['phoneNumber'] as String? : null,
        _phoneService.verifiedPhone,
      ]);

      if (existingDraft != null) {
        _activeRegistration = existingDraft;
        _isPersistedInFirestore = true;
        _restoreStateFromModel(existingDraft);
        // Backfill phone number if an earlier draft saved only the country code
        if (phoneController.text.replaceAll(RegExp(r'[^0-9]'), '').length < 7 &&
            fallbackPhone.isNotEmpty) {
          _populatePhoneControllers(fallbackPhone);
          _phoneService.markPhonePreVerified(fallbackPhone);
        }
        needsPhoneInput = phoneController.text.replaceAll(RegExp(r'[^0-9]'), '').length < 7;
        _listenToActiveRegistration();
      } else {
        _isPersistedInFirestore = false;
        _currentStep = 0;

        final authEmail = (_initialEmail ?? currentUser.email ?? (hasLocalOnboardingForUser ? localOnboarding['email'] as String? : '') ?? '').trim().toLowerCase();

        final String rawPhone = fallbackPhone;

        final bool emailVerifiedState = authEmail.isNotEmpty &&
            (!currentUser.isAnonymous ||
                currentUser.emailVerified ||
                (hasLocalOnboardingForUser &&
                    localOnboarding['emailVerified'] == true) ||
                _emailService.isEmailVerified);
        final bool phoneVerifiedState = rawPhone.isNotEmpty &&
            ((_initialPhoneNumber != null && _initialPhoneNumber!.isNotEmpty) ||
                (currentUser.phoneNumber?.isNotEmpty ?? false) ||
                (hasLocalOnboardingForUser &&
                    localOnboarding['phoneVerified'] == true) ||
                _phoneService.isPhoneVerified);

        if (emailVerifiedState) _emailService.markEmailPreVerified(authEmail);
        if (phoneVerifiedState) _phoneService.markPhonePreVerified(rawPhone);

        emailController.text = authEmail;
        _populatePhoneControllers(rawPhone);
        needsPhoneInput = phoneController.text.replaceAll(RegExp(r'[^0-9]'), '').length < 7;

        final now = DateTime.now();
        _activeRegistration = CollegeRegistration.newDraft(
          requestId: '',
          applicantUid: currentUser.uid,
        ).copyWith(
          representative: Representative(
            fullName: '',
            designation: '',
            email: authEmail,
            emailVerified: emailVerifiedState,
            phoneNumber: '${countryCodeController.text.trim()} ${phoneController.text.trim()}'.trim(),
            phoneVerified: phoneVerifiedState,
          ),
          verification: VerificationState(
            email: ChannelVerification(verified: emailVerifiedState, verifiedAt: emailVerifiedState ? now : null),
            phone: ChannelVerification(verified: phoneVerifiedState, verifiedAt: phoneVerifiedState ? now : null),
          ),
        );
      }
    } catch (e) {
      _errorMessage = _parseErrorMessage(e);
    } finally {
      _setLoading(false);
    }
  }

  void _populatePhoneControllers(String rawPhone) {
    final trimmed = rawPhone.trim();
    if (trimmed.isEmpty) return;

    // 1. Spaced format like "+91 9876543210"
    final spacedMatch = RegExp(r'^(\+\d{1,3})\s+(.+)$').firstMatch(trimmed);
    if (spacedMatch != null) {
      countryCodeController.text = spacedMatch.group(1) ?? '+91';
      phoneController.text = (spacedMatch.group(2) ?? '').replaceAll(RegExp(r'[^0-9]'), '');
      return;
    }

    // 2. Compact E.164 format like "+919876543210" (preserve last 10 digits for India/US)
    if (trimmed.startsWith('+')) {
      final allDigits = trimmed.replaceAll(RegExp(r'[^0-9]'), '');
      if (allDigits.length > 10) {
        final ccLen = allDigits.length - 10;
        countryCodeController.text = '+${allDigits.substring(0, ccLen)}';
        phoneController.text = allDigits.substring(ccLen);
        return;
      }
      if (allDigits.length >= 7) {
        countryCodeController.text = '+91';
        phoneController.text = allDigits;
        return;
      }
      return;
    }

    final digitsOnly = trimmed.replaceAll(RegExp(r'[^0-9]'), '');
    if (digitsOnly.isNotEmpty) {
      countryCodeController.text = '+91';
      phoneController.text = digitsOnly;
    }
  }

  void _listenToActiveRegistration() {
    final reqId = _activeRegistration?.requestId;
    if (!_isPersistedInFirestore || reqId == null || reqId.isEmpty) return;
    if (Firebase.apps.isEmpty) return;
    if (_listeningRequestId == reqId && _registrationSubscription != null) {
      return;
    }
    _registrationSubscription?.cancel();
    _listeningRequestId = reqId;

    _registrationSubscription = FirebaseFirestore.instance
        .collection('college_registration_requests')
        .doc(reqId)
        .snapshots()
        .listen(
          (snapshot) {
        if (!snapshot.exists || snapshot.data() == null || _isDisposed) return;
        final updated = CollegeRegistration.fromMap(snapshot.data()!, snapshot.id);

        if (isSubmitted || updated.status != _activeRegistration?.status) {
          _activeRegistration = updated;
          if (!_isDisposed) notifyListeners();
        }
      },
      onError: (_) {},
    );
  }

  Future<void> loadActiveRegistration() async {
    await _initializeRegistration();
  }

  void _restoreStateFromModel(CollegeRegistration draft) {
    final int stepOffset = draft.currentStep - 1;
    _currentStep = draft.currentStep > 0 ? stepOffset.clamp(0, 4) : 0;

    nameController.text = draft.representative.fullName;
    designationController.text = draft.representative.designation;
    emailController.text = draft.representative.email;

    if (draft.representative.emailVerified || draft.verification.email.verified) {
      _emailService.markEmailPreVerified(draft.representative.email);
    }
    if (draft.representative.phoneVerified || draft.verification.phone.verified) {
      _phoneService.markPhonePreVerified(draft.representative.phoneNumber);
    }

    _populatePhoneControllers(draft.representative.phoneNumber);

    instNameController.text = draft.institution.name;
    websiteController.text = draft.institution.website;
    detectedDomain = draft.institution.officialDomain;

    if (draft.location.placeId.isNotEmpty) {
      selectedLocation = draft.location;
      addressLine1Controller.text = draft.location.addressLine1;
      addressLine2Controller.text = draft.location.addressLine2 ?? '';
      cityController.text = draft.location.city;
      districtController.text = draft.location.district;
      stateController.text = draft.location.state;
      postalCodeController.text = draft.location.postalCode;
      countryController.text = draft.location.country.isNotEmpty ? draft.location.country : 'India';
      isManuallyEdited = draft.location.isConfirmed;

      _updateMapCameraAndMarker(
        draft.location.latitude ?? 13.0827,
        draft.location.longitude ?? 80.2707,
        draft.location.formattedAddress,
      );
    } else {
      clearSelectedLocation();
    }
  }

  void unlockForEditing() {
    if (_activeRegistration?.status == RegistrationStatus.additionalInformationRequired) {
      _restoreStateFromModel(_activeRegistration!);
      _isEditingResubmission = true;
      hasMadeCorrections = false;
      _currentStep = 4;
      _errorMessage = null;
      if (!_isDisposed) notifyListeners();
    }
  }

  Future<void> startFreshAfterRejection() async {
    _setLoading(true);
    try {
      _registrationSubscription?.cancel();
      _registrationSubscription = null;
      _listeningRequestId = null;
      _lastVerifiedDomain = null;
      final previousRep = _activeRegistration?.representative;
      final previousVerification = _activeRegistration?.verification;

      var newDraft = await _repository.createDraft();
      _isPersistedInFirestore = true;

      if (previousRep != null && !isAnonymousSession) {
        final preservedStatus = (previousRep.emailVerified && previousRep.phoneVerified)
            ? RegistrationStatus.institutionDetails
            : previousRep.emailVerified
            ? RegistrationStatus.phoneVerificationPending
            : RegistrationStatus.draft;

        newDraft = newDraft.copyWith(
          status: preservedStatus,
          representative: previousRep,
          verification: previousVerification,
        );
        await _repository.saveStep(newDraft);
      }

      _activeRegistration = newDraft;
      _isEditingResubmission = false;
      _isEditingFromReview = false;
      hasMadeCorrections = false;
      _errorMessage = null;
      _restoreStateFromModel(newDraft);
      _currentStep = 0;
      _listenToActiveRegistration();
    } catch (e) {
      _errorMessage = 'Could not start a new application. Please try again.';
    } finally {
      _setLoading(false);
    }
  }

  Future<void> _persistStepAuthoritatively(CollegeRegistration updatedModel) async {
    final currentUser = await _authService.ensureActiveSession();

    // Inherit requestId if an earlier queued background task already created the draft
    if (updatedModel.requestId.isEmpty &&
        _activeRegistration != null &&
        _activeRegistration!.requestId.isNotEmpty) {
      updatedModel = updatedModel.copyWith(
        requestId: _activeRegistration!.requestId,
        createdAt: _activeRegistration!.createdAt,
      );
    }

    if (!_isPersistedInFirestore || updatedModel.requestId.isEmpty) {
      final serverDraft = await _repository.createDraft();
      _isPersistedInFirestore = true;

      updatedModel = updatedModel.copyWith(
        requestId: serverDraft.requestId,
        applicantUid: currentUser.uid,
        createdAt: serverDraft.createdAt,
        documents: updatedModel.documents.isNotEmpty ? updatedModel.documents : serverDraft.documents,
        review: serverDraft.review,
      );

      // Propagate server-assigned requestId onto live _activeRegistration without clobbering newer edits
      if (_activeRegistration != null && _activeRegistration!.requestId.isEmpty) {
        _activeRegistration = _activeRegistration!.copyWith(
          requestId: serverDraft.requestId,
          applicantUid: currentUser.uid,
          createdAt: serverDraft.createdAt,
          review: serverDraft.review,
        );
      }
    }

    try {
      await _repository.saveStep(updatedModel);
      if (_activeRegistration == null ||
          _activeRegistration!.currentStep <= updatedModel.currentStep) {
        _activeRegistration = updatedModel;
      }
      _listenToActiveRegistration();
    } on TimeoutException {
      final reconciled = await _repository.getActiveRegistration();
      if (reconciled != null && reconciled.currentStep == updatedModel.currentStep) {
        _activeRegistration = reconciled;
        _isPersistedInFirestore = true;
        _listenToActiveRegistration();
        return;
      }
      rethrow;
    }
  }

  Future<void> _enqueueBackgroundPersist(
      CollegeRegistration candidate, {
        int? verifyDomainStep,
        String? domainToVerify,
      }) {
    final completer = Completer<void>();
    _backgroundPersistChain = _backgroundPersistChain.then((_) async {
      if (_isDisposed) {
        completer.complete();
        return;
      }
      try {
        if (verifyDomainStep == 1 &&
            domainToVerify != null &&
            domainToVerify.isNotEmpty &&
            domainToVerify != _lastVerifiedDomain) {
          final domainExists = await _repository.checkDomainExists(
            domainToVerify,
            _activeRegistration?.requestId ?? '',
          );
          if (domainExists) {
            _isDomainAlreadyRegistered = true;
            throw Exception(
              'This official domain (@$domainToVerify) is already registered or pending.',
            );
          }
          _lastVerifiedDomain = domainToVerify;
        }
        await _persistStepAuthoritatively(candidate);
        completer.complete();
      } catch (e, st) {
        completer.completeError(e, st);
      }
    });
    // Prevent unhandled async error if caller does not await
    _backgroundPersistChain = _backgroundPersistChain.catchError((_) {});
    return completer.future;
  }

  Future<bool> saveChangesAndReturnToReview() async {
    if (_activeRegistration == null || _inFlightTransitionStep == _currentStep) {
      return false;
    }
    _errorMessage = null;
    _isDomainAlreadyRegistered = false;

    final previousStep = _currentStep;
    final previousRegistration = _activeRegistration;
    _inFlightTransitionStep = previousStep;
    try {
      final canProceed = await _validateCurrentStepLocal();
      if (!canProceed) {
        if (!_isDisposed) notifyListeners();
        return false;
      }

      final domainSnapshot = detectedDomain;
      _updateRegistrationStateForCurrentStep();

      final updatedStatus = _activeRegistration!.status ==
          RegistrationStatus.additionalInformationRequired
          ? RegistrationStatus.additionalInformationRequired
          : RegistrationStatus.readyForReview;

      final candidate =
      _activeRegistration!.copyWith(currentStep: 5, status: updatedStatus);

      // Instant 0ms UI transition — backend sync runs in background
      _activeRegistration = candidate;
      _currentStep = 4;
      _isEditingFromReview = false;
      if (!_isDisposed) notifyListeners();

      await _enqueueBackgroundPersist(
        candidate,
        verifyDomainStep: previousStep,
        domainToVerify: domainSnapshot,
      );
      return true;
    } catch (e) {
      _currentStep = previousStep;
      _activeRegistration = previousRegistration;
      _errorMessage = _parseErrorMessage(e);
      if (!_isDisposed) notifyListeners();
      return false;
    } finally {
      if (_inFlightTransitionStep == previousStep) {
        _inFlightTransitionStep = null;
      }
    }
  }

  Future<bool> saveAndJump(int targetStep) async {
    if (_activeRegistration == null || _inFlightTransitionStep == _currentStep) {
      return false;
    }
    _errorMessage = null;
    _isDomainAlreadyRegistered = false;

    final previousStep = _currentStep;
    final previousRegistration = _activeRegistration;
    _inFlightTransitionStep = previousStep;
    try {
      final canProceed = await _validateCurrentStepLocal();
      if (!canProceed) {
        if (!_isDisposed) notifyListeners();
        return false;
      }

      final domainSnapshot = detectedDomain;
      _updateRegistrationStateForCurrentStep();

      RegistrationStatus updatedStatus = _activeRegistration!.status;
      if (targetStep == 4) {
        updatedStatus = _isEditingResubmission
            ? RegistrationStatus.additionalInformationRequired
            : RegistrationStatus.readyForReview;
      }

      final clampedTarget = targetStep.clamp(0, 4);
      final candidate = _activeRegistration!
          .copyWith(currentStep: clampedTarget + 1, status: updatedStatus);

      // Instant 0ms UI transition — backend sync runs in background
      _activeRegistration = candidate;
      _currentStep = clampedTarget;
      _isEditingFromReview = false;
      if (!_isDisposed) notifyListeners();

      await _enqueueBackgroundPersist(
        candidate,
        verifyDomainStep: previousStep,
        domainToVerify: domainSnapshot,
      );
      return true;
    } catch (e) {
      _currentStep = previousStep;
      _activeRegistration = previousRegistration;
      _errorMessage = _parseErrorMessage(e);
      if (!_isDisposed) notifyListeners();
      return false;
    } finally {
      if (_inFlightTransitionStep == previousStep) {
        _inFlightTransitionStep = null;
      }
    }
  }

  Future<bool> nextStep() async {
    if (_activeRegistration == null || _inFlightTransitionStep == _currentStep) {
      return false;
    }
    _errorMessage = null;
    _isDomainAlreadyRegistered = false;

    final previousStep = _currentStep;
    final previousRegistration = _activeRegistration;
    _inFlightTransitionStep = previousStep;
    try {
      final canProceed = await _validateCurrentStepLocal();
      if (!canProceed) {
        if (!_isDisposed) notifyListeners();
        return false;
      }

      final domainSnapshot = detectedDomain;
      _updateRegistrationStateForCurrentStep();

      final nextStepIndex = (_currentStep < 4) ? _currentStep + 1 : _currentStep;
      final candidate =
      _activeRegistration!.copyWith(currentStep: nextStepIndex + 1);

      // Instant 0ms UI transition — backend sync runs in background
      _activeRegistration = candidate;
      _currentStep = nextStepIndex;
      if (_currentStep == 4) _isEditingFromReview = false;
      if (!_isDisposed) notifyListeners();

      await _enqueueBackgroundPersist(
        candidate,
        verifyDomainStep: previousStep,
        domainToVerify: domainSnapshot,
      );
      return true;
    } catch (e) {
      _currentStep = previousStep;
      _activeRegistration = previousRegistration;
      _errorMessage = _parseErrorMessage(e);
      if (!_isDisposed) notifyListeners();
      return false;
    } finally {
      if (_inFlightTransitionStep == previousStep) {
        _inFlightTransitionStep = null;
      }
    }
  }

  Future<bool> previousStep() async {
    if (_activeRegistration == null || _currentStep <= 0) {
      return false;
    }
    _errorMessage = null;
    _isDomainAlreadyRegistered = false;

    _updateRegistrationStateForCurrentStep();

    final prevStepIndex = _currentStep - 1;
    final candidate =
    _activeRegistration!.copyWith(currentStep: prevStepIndex + 1);

    _activeRegistration = candidate;
    _currentStep = prevStepIndex;
    if (!_isDisposed) notifyListeners();

    if (_isPersistedInFirestore && candidate.requestId.isNotEmpty) {
      unawaited(_enqueueBackgroundPersist(candidate).catchError((_) {}));
    }
    return true;
  }

  Future<bool> _validateCurrentStepLocal() async {
    await _authService.ensureActiveSession();

    switch (_currentStep) {
      case 0:
        if (!_validateRepresentative()) return false;
        if (!isEmailVerified || !isPhoneVerified) {
          _errorMessage = 'Both official email and office phone must be verified.';
          return false;
        }
        return true;
      case 1:
        return await _validateInstitutionDomain();
      case 2:
        if (!validateLocationForm()) return false;
        return selectedLocation != null;
      case 3:
        final hasAuth = uploadedDocuments.any((d) => d.type == 'Proof of Authority');
        final hasRecog = uploadedDocuments.any((d) => d.type == 'Institution Recognition');
        if (!hasAuth || !hasRecog) {
          _errorMessage = 'Please upload all the required documents before clicking Continue.';
          return false;
        }
        return true;
      default:
        return true;
    }
  }

  bool _validateRepresentative() {
    bool isValid = true;

    final name = nameController.text.trim();
    if (name.isEmpty || name.length < 2) {
      nameError = 'Please type in your full name.';
      isValid = false;
    } else {
      nameError = null;
    }

    final designation = designationController.text.trim();
    if (designation.isEmpty || designation.length < 2) {
      designationError = 'Please type in your official job title (like Principal or Director).';
      isValid = false;
    } else {
      designationError = null;
    }

    final email = emailController.text.trim().toLowerCase();
    final domainValidation = EmailDomainValidator.validate(email);
    if (!domainValidation.isValid) {
      emailError = domainValidation.errorMessage ??
          'Please use your official institutional email address.';
      isValid = false;
    } else {
      emailError = null;
    }

    final cCode = countryCodeController.text.trim();
    if (!cCode.startsWith('+') || cCode.length < 2) {
      phoneError = 'Please enter a valid country code (like +91).';
      isValid = false;
    } else {
      final cleanPhone = phoneController.text.replaceAll(RegExp(r'[^0-9]'), '');
      if (cleanPhone.length < 7 || cleanPhone.length > 15) {
        phoneError = 'This phone number doesn\'t look quite right. Please check it again.';
        isValid = false;
      } else {
        phoneError = null;
      }
    }

    if (!isValid && _errorMessage == null) {
      _errorMessage = nameError ?? designationError ?? emailError ?? phoneError;
    }
    if (!_isDisposed) notifyListeners();
    return isValid;
  }

  Future<bool> _validateInstitutionDomain() async {
    final name = instNameController.text.trim();
    final rawUrl = websiteController.text.trim().replaceAll(RegExp(r'\.+$'), '');

    if (name.length < 3) {
      _errorMessage = 'Please enter the full, official name of your college or university.';
      return false;
    }

    final validation = WebsiteValidator.validate(rawUrl);
    if (!validation.isValid) {
      _errorMessage = 'The website link doesn\'t look quite right. Please check it again.';
      return false;
    }

    final uri = Uri.tryParse(validation.normalizedUrl);

    if (uri == null || uri.host.isEmpty || uri.host.endsWith('.')) {
      _errorMessage = 'The website link has extra dots at the end. Please remove them.';
      return false;
    }

    final extractedDomain = uri.host.replaceFirst(RegExp(r'^www\.'), '').toLowerCase();
    final domainRegex = RegExp(r'^[a-z0-9]+([\-\.]{1}[a-z0-9]+)*\.[a-z]{2,}$');

    if (!domainRegex.hasMatch(extractedDomain)) {
      _errorMessage = 'Please make sure the link ends with a valid extension, like .com or .edu.';
      return false;
    }

    if (EmailDomainValidator.blockedPersonalProviders.contains(extractedDomain) ||
        _blockedPersonalDomains.contains(extractedDomain)) {
      _errorMessage = 'Please enter the official college website. Personal websites are not allowed.';
      return false;
    }

    final verifiedEmail = _activeRegistration?.representative.email ?? emailController.text;
    final repEmailDomain = verifiedEmail.trim().split('@').last.toLowerCase();
    final matchStatus = DomainMatchStatusExtension.evaluate(repEmailDomain, extractedDomain);

    if (matchStatus == DomainMatchStatus.mismatch) {
      _errorMessage = 'It looks like this website ($extractedDomain) doesn\'t quite match your verified email (@$repEmailDomain). Please enter the exact main website for your college.';
      return false;
    }

    detectedDomain = extractedDomain;
    return true;
  }

  void _updateRegistrationStateForCurrentStep() {
    final now = DateTime.now();
    switch (_currentStep) {
      case 0:
        _activeRegistration = _activeRegistration!.copyWith(
          status: RegistrationStatus.institutionDetails,
          representative: Representative(
            fullName: nameController.text.trim(),
            designation: designationController.text.trim(),
            email: emailController.text.trim().toLowerCase(),
            phoneNumber: '${countryCodeController.text.trim()} ${phoneController.text.trim()}'.trim(),
            emailVerified: isEmailVerified,
            phoneVerified: isPhoneVerified,
          ),
          verification: VerificationState(
            email: ChannelVerification(
              verified: isEmailVerified,
              verifiedAt: _activeRegistration?.verification.email.verifiedAt ?? now,
            ),
            phone: ChannelVerification(
              verified: isPhoneVerified,
              verifiedAt: _activeRegistration?.verification.phone.verifiedAt ?? now,
            ),
          ),
        );
        break;
      case 1:
        final institutionName = instNameController.text.trim();
        final primaryWebsiteUrl = websiteController.text.trim().replaceAll(RegExp(r'\.+$'), '');

        String sName = _activeRegistration!.institution.shortName;
        if (sName.isEmpty || _activeRegistration!.institution.name != institutionName) {
          sName = InstitutionDetails.deriveShortName(institutionName, detectedDomain);
        }

        var currentWebsites = List<InstitutionWebsite>.from(_activeRegistration!.institution.websites);
        if (currentWebsites.isEmpty) {
          currentWebsites.add(
            InstitutionWebsite(
              id: 'website_primary',
              type: 'Official College/University Website',
              url: primaryWebsiteUrl,
              description: 'Main institutional website',
              isPrimary: true,
              createdAt: now,
              updatedAt: now,
            ),
          );
        } else {
          final idx = currentWebsites.indexWhere((w) => w.isPrimary);
          if (idx != -1) {
            currentWebsites[idx] = currentWebsites[idx].copyWith(
              url: primaryWebsiteUrl,
              updatedAt: now,
            );
          }
        }

        _activeRegistration = _activeRegistration!.copyWith(
          status: _activeRegistration!.location.placeId.isNotEmpty
              ? _activeRegistration!.status
              : RegistrationStatus.locationPending,
          institution: InstitutionDetails(
            name: institutionName,
            shortName: sName,
            website: primaryWebsiteUrl,
            officialDomain: detectedDomain,
            websites: currentWebsites,
          ),
        );
        break;
      case 2:
        if (selectedLocation == null) break;

        final updatedAddress1 = addressLine1Controller.text.trim();
        final updatedAddress2 = addressLine2Controller.text.trim();
        final updatedCity = cityController.text.trim();
        final updatedDistrict = districtController.text.trim();
        final updatedState = stateController.text.trim();
        final updatedPostal = postalCodeController.text.trim();
        final updatedCountry = countryController.text.trim();

        final formatted =
            '$updatedAddress1, ${updatedAddress2.isNotEmpty ? '$updatedAddress2, ' : ''}$updatedCity, $updatedState $updatedPostal, $updatedCountry';

        selectedLocation = InstitutionLocation(
          placeId: selectedLocation!.placeId,
          latitude: selectedLocation!.latitude ?? 13.0827,
          longitude: selectedLocation!.longitude ?? 80.2707,
          formattedAddress: formatted,
          addressLine1: updatedAddress1,
          addressLine2: updatedAddress2.isNotEmpty ? updatedAddress2 : null,
          city: updatedCity,
          district: updatedDistrict,
          state: updatedState,
          country: updatedCountry.isNotEmpty ? updatedCountry : 'India',
          postalCode: updatedPostal,
          isConfirmed: true,
        );

        _activeRegistration = _activeRegistration!.copyWith(
          status: _activeRegistration!.documents.isNotEmpty
              ? _activeRegistration!.status
              : RegistrationStatus.documentsPending,
          location: selectedLocation,
        );
        break;
      case 3:
        final isChangesRequired = _activeRegistration!.status == RegistrationStatus.additionalInformationRequired || _isEditingResubmission;
        _activeRegistration = _activeRegistration!.copyWith(
          status: isChangesRequired ? RegistrationStatus.additionalInformationRequired : RegistrationStatus.readyForReview,
        );
        break;
    }
  }

  Future<void> addWebsite({required String type, required String url, String? description}) async {
    if (_activeRegistration == null) return;

    final newWeb = InstitutionWebsite(
      id: 'web_${DateTime.now().millisecondsSinceEpoch}',
      type: type.trim(),
      url: url.trim(),
      description: description?.trim(),
      isPrimary: false,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    final existingWebsites = List<InstitutionWebsite>.from(_activeRegistration!.institution.websites);
    existingWebsites.add(newWeb);

    final prevRegistration = _activeRegistration;
    final candidate = _activeRegistration!.copyWith(
      institution: _activeRegistration!.institution.copyWith(websites: existingWebsites),
    );
    _activeRegistration = candidate;
    _markAsCorrected();
    if (!_isDisposed) notifyListeners();

    try {
      await _persistStepAuthoritatively(candidate);
    } catch (_) {
      if (!_isDisposed) {
        _activeRegistration = prevRegistration;
        errorMessage = 'Your internet is a bit shaky. We couldn\'t save the platform.';
        notifyListeners();
      }
    }
  }

  Future<void> updateWebsite({required String id, required String type, required String url, String? description}) async {
    if (_activeRegistration == null) return;

    final existingWebsites = List<InstitutionWebsite>.from(_activeRegistration!.institution.websites);
    final index = existingWebsites.indexWhere((w) => w.id == id);
    if (index != -1) {
      existingWebsites[index] = existingWebsites[index].copyWith(
        type: type.trim(),
        url: url.trim(),
        description: description?.trim(),
        updatedAt: DateTime.now(),
      );

      final prevRegistration = _activeRegistration;
      final candidate = _activeRegistration!.copyWith(
        institution: _activeRegistration!.institution.copyWith(websites: existingWebsites),
      );
      _activeRegistration = candidate;
      _markAsCorrected();
      if (!_isDisposed) notifyListeners();

      try {
        await _persistStepAuthoritatively(candidate);
      } catch (_) {
        if (!_isDisposed) {
          _activeRegistration = prevRegistration;
          errorMessage = 'Your internet is a bit shaky. We couldn\'t update the platform.';
          notifyListeners();
        }
      }
    }
  }

  Future<void> removeWebsite(String id) async {
    if (_activeRegistration == null) return;

    final existingWebsites = List<InstitutionWebsite>.from(_activeRegistration!.institution.websites);
    existingWebsites.removeWhere((w) => w.id == id && !w.isPrimary);

    final prevRegistration = _activeRegistration;
    final candidate = _activeRegistration!.copyWith(
      institution: _activeRegistration!.institution.copyWith(websites: existingWebsites),
    );
    _activeRegistration = candidate;
    _markAsCorrected();
    if (!_isDisposed) notifyListeners();

    try {
      await _persistStepAuthoritatively(candidate);
    } catch (_) {
      if (!_isDisposed) {
        _activeRegistration = prevRegistration;
        errorMessage = 'Your internet is a bit shaky. We couldn\'t remove the platform.';
        notifyListeners();
      }
    }
  }

  void onMapCreated(GoogleMapController controller) {
    mapController = controller;
    if (selectedLocation != null) {
      _updateMapCameraAndMarker(
        selectedLocation!.latitude ?? 13.0827,
        selectedLocation!.longitude ?? 80.2707,
        selectedLocation!.formattedAddress,
      );
    }
  }

  void _updateMapCameraAndMarker(double lat, double lng, String title) {
    final pos = LatLng(lat, lng);
    mapMarkers = {
      Marker(
        markerId: const MarkerId('institution_marker'),
        position: pos,
        infoWindow: InfoWindow(title: title),
      ),
    };

    if (!_isDisposed && mapController != null) {
      try {
        mapController!.animateCamera(CameraUpdate.newLatLngZoom(pos, 15.0));
      } catch (_) {}
    }

    if (!_isDisposed) notifyListeners();
  }

  void onLocationSearchChanged(String query) {
    _markAsCorrected();
    if (_errorMessage != null) _errorMessage = null;

    if (_searchDebounce?.isActive ?? false) _searchDebounce!.cancel();
    if (query.trim().isEmpty) {
      searchResults = [];
      isLocationLoading = false;
      if (!_isDisposed) notifyListeners();
      return;
    }

    isLocationLoading = true;
    if (!_isDisposed) notifyListeners();

    _searchDebounce = Timer(const Duration(milliseconds: 400), () async {
      if (_isDisposed) return;
      try {
        searchResults = await _locationService.searchInstitutions(query);
      } catch (e) {
        if (!_isDisposed) _errorMessage = _parseErrorMessage(e);
      } finally {
        if (!_isDisposed) {
          isLocationLoading = false;
          notifyListeners();
        }
      }
    });
  }

  Future<void> selectSearchResult(InstitutionSearchResult result) async {
    _markAsCorrected();
    isLocationLoading = true;
    _errorMessage = null;
    if (!_isDisposed) notifyListeners();

    try {
      final details = await _locationService.getPlaceDetails(result.placeId);
      if (details != null) {
        selectedLocation = details;
        addressLine1Controller.text = details.addressLine1;
        addressLine2Controller.text = details.addressLine2 ?? '';
        cityController.text = details.city;
        districtController.text = details.district;
        stateController.text = details.state;
        postalCodeController.text = details.postalCode;
        countryController.text = details.country.isNotEmpty ? details.country : 'India';
        isManuallyEdited = false;

        _updateMapCameraAndMarker(
          details.latitude ?? 13.0827,
          details.longitude ?? 80.2707,
          details.formattedAddress,
        );
        searchResults = [];
        locationSearchController.clear();
      } else {
        _errorMessage = 'We couldn\'t load the details for this location. Please try searching again.';
      }
    } catch (e) {
      _errorMessage = _parseErrorMessage(e);
    } finally {
      isLocationLoading = false;
      if (!_isDisposed) notifyListeners();
    }
  }

  void markAddressAsEdited() {
    _markAsCorrected();
    bool needsUpdate = false;
    if (!isManuallyEdited) {
      isManuallyEdited = true;
      needsUpdate = true;
    }
    if (_errorMessage != null) {
      _errorMessage = null;
      needsUpdate = true;
    }
    if (needsUpdate && !_isDisposed) notifyListeners();
  }

  bool validateLocationForm() {
    if (selectedLocation == null) {
      _errorMessage = 'Please search for your campus using the map search bar above first.';
      if (!_isDisposed) notifyListeners();
      return false;
    }

    if (addressLine1Controller.text.trim().length < 3) {
      _errorMessage = 'Please enter the street address.';
      if (!_isDisposed) notifyListeners();
      return false;
    }
    if (cityController.text.trim().length < 2) {
      _errorMessage = 'Please enter the city or town.';
      if (!_isDisposed) notifyListeners();
      return false;
    }
    if (districtController.text.trim().length < 2) {
      _errorMessage = 'Please enter the district.';
      if (!_isDisposed) notifyListeners();
      return false;
    }
    if (stateController.text.trim().length < 2) {
      _errorMessage = 'Please enter the state or province.';
      if (!_isDisposed) notifyListeners();
      return false;
    }
    if (countryController.text.trim().length < 2) {
      _errorMessage = 'Please enter the country.';
      if (!_isDisposed) notifyListeners();
      return false;
    }
    final postal = postalCodeController.text.trim();
    if (postal.length < 4 || postal.length > 10) {
      _errorMessage = 'Please enter a valid ZIP or PIN code.';
      if (!_isDisposed) notifyListeners();
      return false;
    }

    _errorMessage = null;
    return true;
  }

  void clearSelectedLocation() {
    selectedLocation = null;
    locationSearchController.clear();
    addressLine1Controller.clear();
    addressLine2Controller.clear();
    cityController.clear();
    districtController.clear();
    stateController.clear();
    postalCodeController.clear();
    countryController.text = 'India';
    mapMarkers.clear();
    if (!_isDisposed) notifyListeners();
  }

  void clearGlobalError() {
    _markAsCorrected();
    if (_errorMessage != null || _isDomainAlreadyRegistered) {
      _errorMessage = null;
      _isDomainAlreadyRegistered = false;
      if (!_isDisposed) notifyListeners();
    }
  }

  void clearNameError() {
    _markAsCorrected();
    if (nameError != null) {
      nameError = null;
      if (!_isDisposed) notifyListeners();
    }
  }

  void clearDesignationError() {
    _markAsCorrected();
    if (designationError != null) {
      designationError = null;
      if (!_isDisposed) notifyListeners();
    }
  }

  void onEmailChanged(String value) {
    _markAsCorrected();
    final cleanVal = value.trim().toLowerCase();
    _emailService.invalidateIfChanged(cleanVal);
    if (emailError != null) emailError = null;
    if (!_isDisposed) notifyListeners();
  }

  void _invalidatePhoneIfChanged() {
    final currentFullPhone = '${countryCodeController.text.trim()} ${phoneController.text.trim()}'.trim();
    _phoneService.invalidateIfChanged(currentFullPhone);
    if (phoneError != null) phoneError = null;
    if (!_isDisposed) notifyListeners();
  }

  void onPhoneChanged(String val) {
    _markAsCorrected();
    _invalidatePhoneIfChanged();
  }

  /// Used only when a previously created draft is missing its phone digits on Step 0.
  void updateMissingPhoneNumber(String val) {
    _markAsCorrected();
    if (phoneError != null) phoneError = null;
    if (_errorMessage != null) _errorMessage = null;
    final digits = val.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length >= 7) {
      _phoneService.markPhonePreVerified(
        '${countryCodeController.text.trim()} ${val.trim()}'.trim(),
      );
    }
    if (!_isDisposed) notifyListeners();
  }

  void onCountryCodeChanged(String val) {
    _markAsCorrected();
    _invalidatePhoneIfChanged();
  }

  Future<void> pickAndUploadDocument(String documentType) async {
    if (uploadProgress.containsKey(documentType) || _activeRegistration == null) {
      return;
    }

    _errorMessage = null;
    try {
      final currentUser = await _authService.ensureActiveSession();

      if (!_isPersistedInFirestore || _activeRegistration!.requestId.isEmpty) {
        await _persistStepAuthoritatively(_activeRegistration!);
      }

      final doc = await _uploadService.pickAndUploadDocument(
        requestId: _activeRegistration!.requestId,
        documentType: documentType,
        uid: currentUser.uid,
        onProgress: (progress) {
          uploadProgress[documentType] = progress;
          if (!_isDisposed) notifyListeners();
        },
      );

      if (doc != null) {
        final currentDocs = List<RegistrationDocument>.from(uploadedDocuments);
        final existingIndex = currentDocs.indexWhere((d) => d.type == documentType);

        RegistrationDocument? oldDoc;
        if (existingIndex != -1) {
          oldDoc = currentDocs.removeAt(existingIndex);
        }

        currentDocs.add(doc);
        final previousRegistration = _activeRegistration;
        final candidate = _activeRegistration!.copyWith(documents: currentDocs);
        _activeRegistration = candidate;
        _markAsCorrected();
        if (!_isDisposed) notifyListeners();

        try {
          await _repository.saveStep(candidate);
          if (oldDoc != null) {
            await _uploadService.deleteDocument(oldDoc.storagePath).catchError((_) {});
          }
        } catch (e) {
          if (!_isDisposed) {
            _activeRegistration = previousRegistration;
            _errorMessage = 'We couldn\'t save your document. Please check your internet and try again.';
            notifyListeners();
          }
        }
      }
    } catch (e) {
      if (!_isDisposed) {
        _errorMessage = _parseErrorMessage(e);
      }
    } finally {
      uploadProgress.remove(documentType);
      if (!_isDisposed) notifyListeners();
    }
  }

  Future<void> removeDocument(String documentType) async {
    final currentDocs = List<RegistrationDocument>.from(uploadedDocuments);
    final index = currentDocs.indexWhere((d) => d.type == documentType);

    if (index != -1) {
      final doc = currentDocs[index];
      currentDocs.removeAt(index);

      final previousRegistration = _activeRegistration;
      _activeRegistration = _activeRegistration!.copyWith(documents: currentDocs);
      _markAsCorrected();
      if (!_isDisposed) notifyListeners();

      _repository.saveStep(_activeRegistration!).then((_) {
        _uploadService.deleteDocument(doc.storagePath).catchError((_) {});
      }).catchError((_) {
        if (!_isDisposed) {
          _activeRegistration = previousRegistration;
          errorMessage = 'Your internet is a bit shaky. We couldn\'t remove the document right now.';
        }
      });
    }
  }

  Future<bool> submitFinalApplication() async {
    if (isFinalSubmitting || _activeRegistration == null) return false;

    if (!_validateRepresentative()) {
      _errorMessage = 'Please complete all Representative details.';
      if (!_isDisposed) notifyListeners();
      return false;
    }
    if (!isEmailVerified || !isPhoneVerified) {
      _errorMessage = 'Both official email and office phone verification must remain valid.';
      if (!_isDisposed) notifyListeners();
      return false;
    }
    final instValid = await _validateInstitutionDomain();
    if (!instValid) {
      if (!_isDisposed) notifyListeners();
      return false;
    }
    if (!validateLocationForm()) {
      return false;
    }
    final hasAuth = uploadedDocuments.any((d) => d.type == 'Proof of Authority');
    final hasRecog = uploadedDocuments.any((d) => d.type == 'Institution Recognition');
    if (!hasAuth || !hasRecog) {
      _errorMessage = 'Please upload all required authorization documents before submitting.';
      if (!_isDisposed) notifyListeners();
      return false;
    }

    final canSubmit = _activeRegistration!.status == RegistrationStatus.readyForReview ||
        _activeRegistration!.status == RegistrationStatus.additionalInformationRequired ||
        _activeRegistration!.status.isEditable;

    if (!canSubmit) {
      _errorMessage = 'Please finish all the required steps before sending your application.';
      if (!_isDisposed) notifyListeners();
      return false;
    }

    isFinalSubmitting = true;
    if (!_isDisposed) notifyListeners();

    try {
      await _authService.ensureActiveSession();
      _updateRegistrationStateForCurrentStep();

      final wasResubmission = _isEditingResubmission || _activeRegistration!.status == RegistrationStatus.additionalInformationRequired;

      final candidate = _activeRegistration!.copyWith(
        status: wasResubmission ? RegistrationStatus.additionalInformationRequired : RegistrationStatus.readyForReview,
      );

      await _backgroundPersistChain;
      await _persistStepAuthoritatively(candidate);
      await _repository.submitRegistration(_activeRegistration!.requestId);

      _isEditingResubmission = false;
      _isEditingFromReview = false;

      _activeRegistration = _activeRegistration!.copyWith(
        status: wasResubmission ? RegistrationStatus.resubmitted : RegistrationStatus.submitted,
        currentStep: 8,
      );

      _errorMessage = null;
      _listenToActiveRegistration();
      if (!_isDisposed) notifyListeners();
      return true;
    } on TimeoutException {
      try {
        final serverState = await _repository.getActiveRegistration();
        if (serverState != null &&
            (serverState.status == RegistrationStatus.submitted || serverState.status == RegistrationStatus.resubmitted)) {
          _isEditingResubmission = false;
          _isEditingFromReview = false;
          _activeRegistration = serverState;
          _errorMessage = null;
          _listenToActiveRegistration();
          if (!_isDisposed) notifyListeners();
          return true;
        }
      } catch (_) {}
      _errorMessage = 'The submission request timed out. Please check your connection and try again.';
      return false;
    } catch (e) {
      _errorMessage = _parseErrorMessage(e);
      return false;
    } finally {
      isFinalSubmitting = false;
      if (!_isDisposed) notifyListeners();
    }
  }

  Future<void> restartRegistration(BuildContext context) async {
    _setLoading(true);
    _registrationSubscription?.cancel();
    await DraftService.clearDraft();
    await _authService.signOut();
    if (context.mounted) {
      context.go(AppRoutes.welcome);
    }
  }

  String _parseErrorMessage(dynamic e) {
    debugPrint('[CollegeRegistrationController] Error: $e');
    final raw = e.toString().toLowerCase();
    if (raw.contains('firebase_storage/unauthorized') ||
        raw.contains('storage/unauthorized')) {
      return 'We could not upload your file right now. Please sign in again and try uploading.';
    } else if (raw.contains('permission-denied') ||
        raw.contains('permission_denied')) {
      return 'We couldn\'t save or submit your registration right now. Please try again.';
    } else if (raw.contains('invalid state') ||
        raw.contains('cannot be submitted') ||
        raw.contains('failed-precondition')) {
      return 'This request cannot be updated at this stage.';
    } else if (raw.contains('domain uniqueness violation') ||
        raw.contains('already registered or pending')) {
      return 'This official institutional domain is already registered or has a pending application.';
    } else if (raw.contains('too-many-requests') ||
        raw.contains('resource-exhausted')) {
      return 'You\'ve tried too many times. Please wait a few minutes and try again.';
    } else if (raw.contains('network-request-failed') ||
        raw.contains('clientexception') ||
        raw.contains('socketexception') ||
        raw.contains('timeoutexception') ||
        raw.contains('unavailable')) {
      return 'Your internet connection seems unstable. Your entered details are safe—please try again.';
    } else if (raw.contains('firebaseexception') ||
        raw.contains('cloud_firestore') ||
        raw.contains('platformexception')) {
      return 'Something went wrong while saving your registration. Please try again.';
    }
    return e.toString().replaceFirst(RegExp(r'^(Exception:\s*|FirebaseException:\s*)'), '').trim();
  }

  @override
  void dispose() {
    _isDisposed = true;
    _registrationSubscription?.cancel();
    nameController.dispose();
    designationController.dispose();
    emailController.dispose();
    emailOtpController.dispose();
    countryCodeController.dispose();
    phoneController.dispose();
    phoneOtpController.dispose();
    instNameController.dispose();
    websiteController.dispose();
    locationSearchController.dispose();
    addressLine1Controller.dispose();
    addressLine2Controller.dispose();
    cityController.dispose();
    districtController.dispose();
    stateController.dispose();
    postalCodeController.dispose();
    countryController.dispose();
    mapController?.dispose();
    _searchDebounce?.cancel();
    super.dispose();
  }
}