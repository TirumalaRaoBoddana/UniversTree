import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/validators/email_domain_validator.dart';
import '../../../routing/app_routes.dart';
import '../../../services/draft_service.dart';
import '../../../services/registration_auth_service.dart';
import '../../../services/verification_service.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/app_text_field.dart';
import '../../../repositories/college_registration_repository.dart';

enum CollegeAdminAuthStage {
  emailEntry,
  emailOtpVerification,
  passwordSetup,
  phoneEntry,
  phoneOtpVerification,
}

class CountryDialInfo {
  final String name;
  final String code;
  final String dialCode;
  final String flag;

  const CountryDialInfo({
    required this.name,
    required this.code,
    required this.dialCode,
    required this.flag,
  });
}

class CollegeAdminOnboardingScreen extends StatefulWidget {
  final RegistrationAuthService? authService;
  final EmailVerificationService? emailService;
  final PhoneVerificationService? phoneService;
  final CollegeRegistrationRepository? registrationRepository;

  const CollegeAdminOnboardingScreen({
    super.key,
    this.authService,
    this.emailService,
    this.phoneService,
    this.registrationRepository,
  });

  @override
  State<CollegeAdminOnboardingScreen> createState() =>
      _CollegeAdminOnboardingScreenState();
}

class _CollegeAdminOnboardingScreenState
    extends State<CollegeAdminOnboardingScreen> {
  late final RegistrationAuthService _authService;
  late final EmailVerificationService _emailService;
  late final PhoneVerificationService _phoneService;
  late final CollegeRegistrationRepository _registrationRepository;

  CollegeAdminAuthStage _stage = CollegeAdminAuthStage.emailEntry;

  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _emailOtpController = TextEditingController();
  final FocusNode _emailOtpFocusNode = FocusNode();
  String? _emailError;

  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
  TextEditingController();
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  String? _passwordError;
  String? _confirmPasswordError;

  CountryDialInfo _selectedCountry = const CountryDialInfo(
    name: 'India',
    code: 'IN',
    dialCode: '+91',
    flag: '🇮🇳',
  );

  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _phoneOtpController = TextEditingController();
  final FocusNode _phoneOtpFocusNode = FocusNode();
  String? _phoneError;

  bool _isBusy = false;
  String? _bannerError;
  String? _bannerInfo;

  Timer? _cooldownTimer;
  int _resendSeconds = 0;

  Timer? _lockoutTimer;
  int _lockoutSeconds = 0;

  int _emailResendCount = 0;
  int _phoneResendCount = 0;
  int _failedVerificationCount = 0;

  final List<CountryDialInfo> _countries = const [
    CountryDialInfo(name: 'India', code: 'IN', dialCode: '+91', flag: '🇮🇳'),
    CountryDialInfo(name: 'United States', code: 'US', dialCode: '+1', flag: '🇺🇸'),
    CountryDialInfo(name: 'United Kingdom', code: 'GB', dialCode: '+44', flag: '🇬🇧'),
    CountryDialInfo(name: 'Canada', code: 'CA', dialCode: '+1', flag: '🇨🇦'),
    CountryDialInfo(name: 'Australia', code: 'AU', dialCode: '+61', flag: '🇦🇺'),
    CountryDialInfo(name: 'Germany', code: 'DE', dialCode: '+49', flag: '🇩🇪'),
    CountryDialInfo(name: 'France', code: 'FR', dialCode: '+33', flag: '🇫🇷'),
    CountryDialInfo(name: 'Japan', code: 'JP', dialCode: '+81', flag: '🇯🇵'),
    CountryDialInfo(name: 'Singapore', code: 'SG', dialCode: '+65', flag: '🇸🇬'),
    CountryDialInfo(name: 'United Arab Emirates', code: 'AE', dialCode: '+971', flag: '🇦🇪'),
  ];

  @override
  void initState() {
    super.initState();
    _authService = widget.authService ?? RegistrationAuthService();
    _emailService = widget.emailService ??
        EmailVerificationService(registrationAuth: _authService);
    _phoneService = widget.phoneService ??
        PhoneVerificationService(registrationAuth: _authService);
    _registrationRepository = widget.registrationRepository ??
        FirestoreCollegeRegistrationRepository();

    final fbUser = fb.FirebaseAuth.instance.currentUser;
    if (fbUser != null && !fbUser.isAnonymous && fbUser.email != null) {
      final activeEmail = fbUser.email!.trim().toLowerCase();
      _emailController.text = activeEmail;
      _emailService.markEmailPreVerified(activeEmail);
      _stage = CollegeAdminAuthStage.phoneEntry;
    }

    _restoreOrInspectSession();
  }

  @override
  void dispose() {
    _cooldownTimer?.cancel();
    _lockoutTimer?.cancel();
    _emailController.dispose();
    _emailOtpController.dispose();
    _emailOtpFocusNode.dispose(); // Fixed memory leak
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _phoneController.dispose();
    _phoneOtpController.dispose();
    _phoneOtpFocusNode.dispose(); // Fixed memory leak
    super.dispose();
  }

  void _startCooldownTimer([int seconds = 60]) {
    _cooldownTimer?.cancel();
    if (!mounted) return;
    setState(() => _resendSeconds = seconds);
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_resendSeconds <= 1) {
        timer.cancel();
        setState(() => _resendSeconds = 0);
      } else {
        setState(() => _resendSeconds--);
      }
    });
  }

  Future<void> _startLockoutTimer([int seconds = 120]) async {
    _lockoutTimer?.cancel();

    // Persist lockout state securely to prevent app restart bypasses
    final lockoutUntil = DateTime.now().millisecondsSinceEpoch + (seconds * 1000);
    try {
      final existingDraft = await DraftService.loadDraft() ?? {};
      existingDraft['lockout_until'] = lockoutUntil;
      await DraftService.saveDraft(existingDraft);
    } catch (_) {}

    if (!mounted) return;
    setState(() {
      _lockoutSeconds = seconds;
      _isBusy = false;
    });

    _lockoutTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_lockoutSeconds <= 1) {
        timer.cancel();
        _clearPersistedLockout();
        setState(() {
          _lockoutSeconds = 0;
          _failedVerificationCount = 0;
          _bannerError = null;
        });
      } else {
        setState(() {
          _lockoutSeconds--;
          _bannerError =
          'Too many incorrect attempts. Please wait ${_lockoutSeconds}s before trying again.';
        });
      }
    });
  }

  Future<void> _clearPersistedLockout() async {
    try {
      final existingDraft = await DraftService.loadDraft();
      if (existingDraft != null) {
        existingDraft.remove('lockout_until');
        await DraftService.saveDraft(existingDraft);
      }
    } catch (_) {}
  }

  void _transitionToStage(CollegeAdminAuthStage nextStage) {
    if (!mounted) return;
    setState(() {
      _stage = nextStage;
      _bannerError = null;
      _bannerInfo = null;
      _failedVerificationCount = 0;
      _lockoutSeconds = 0;
      _lockoutTimer?.cancel();
    });
  }

  Future<void> _restoreOrInspectSession() async {
    try {
      // Inspect persistent lockout state on boot
      final localSession = await DraftService.loadDraft();
      if (localSession != null && localSession['lockout_until'] != null) {
        final lockoutUntil = localSession['lockout_until'] as int;
        final remainingMs = lockoutUntil - DateTime.now().millisecondsSinceEpoch;
        if (remainingMs > 0) {
          final remainingSec = (remainingMs / 1000).ceil();
          if (mounted) {
            _startLockoutTimer(remainingSec);
          }
        } else {
          await _clearPersistedLockout();
        }
      }

      final fbUser = fb.FirebaseAuth.instance.currentUser;
      if (fbUser == null) return;

      if (fbUser.isAnonymous) {
        await fb.FirebaseAuth.instance.signOut();
        if (mounted && _stage != CollegeAdminAuthStage.emailEntry) {
          setState(() => _stage = CollegeAdminAuthStage.emailEntry);
        }
        return;
      }

      if (fbUser.phoneNumber != null && fbUser.phoneNumber!.isNotEmpty) {
        _phoneService.markPhonePreVerified(fbUser.phoneNumber!);
        if (mounted) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) context.go(AppRoutes.collegeRegister);
          });
        }
        return;
      }

      if (localSession != null &&
          localSession['uid'] == fbUser.uid &&
          localSession['phoneVerified'] == true) {
        final savedPhone =
        (localSession['phoneNumber'] as String? ?? '').trim();
        if (savedPhone.replaceAll(RegExp(r'[^0-9]'), '').length >= 7) {
          _phoneService.markPhonePreVerified(savedPhone);
          if (mounted) {
            context.go(
              AppRoutes.collegeRegister,
              extra: {
                'email': fbUser.email ?? localSession['email'],
                'phoneNumber': savedPhone,
              },
            );
          }
          return;
        }
      }

      final existingDraft =
      await _registrationRepository.getActiveRegistration();
      if (existingDraft != null &&
          (existingDraft.representative.phoneVerified ||
              existingDraft.verification.phone.verified) &&
          existingDraft.representative.phoneNumber
              .replaceAll(RegExp(r'[^0-9]'), '')
              .length >=
              7) {
        _phoneService.markPhonePreVerified(
            existingDraft.representative.phoneNumber);
        if (mounted) {
          context.go(
            AppRoutes.collegeRegister,
            extra: {
              'email': fbUser.email ?? existingDraft.representative.email,
              'phoneNumber': existingDraft.representative.phoneNumber,
            },
          );
        }
      }
    } catch (_) {}
  }

  String _getFormattedGlobalPhone() {
    final rawNumber =
    _phoneController.text.trim().replaceAll(RegExp(r'[^0-9]'), '');
    return '${_selectedCountry.dialCode}$rawNumber';
  }

  String _getSpacedPhoneForDraft() {
    final rawNumber =
    _phoneController.text.trim().replaceAll(RegExp(r'[^0-9]'), '');
    return '${_selectedCountry.dialCode} $rawNumber';
  }

  void _showCountryPicker() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).brightness == Brightness.dark
          ? const Color(0xFF1E293B)
          : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (context) {
        String searchQuery = '';
        return StatefulBuilder(
          builder: (context, setModalState) {
            final filteredCountries = _countries.where((c) {
              return c.name.toLowerCase().contains(searchQuery.toLowerCase()) ||
                  c.dialCode.contains(searchQuery) ||
                  c.code.toLowerCase().contains(searchQuery.toLowerCase());
            }).toList();

            return Container(
              height: MediaQuery.of(context).size.height * 0.7, // Fixed arithmetic bug
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Select Country',
                        style: TextStyle(
                            fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    autofocus: true,
                    decoration: InputDecoration(
                      hintText: 'Search country or code...',
                      prefixIcon: const Icon(Icons.search_rounded),
                      filled: true,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                    ),
                    onChanged: (val) {
                      setModalState(() {
                        searchQuery = val;
                      });
                    },
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: ListView.builder(
                      itemCount: filteredCountries.length,
                      itemBuilder: (context, index) {
                        final country = filteredCountries[index];
                        return ListTile(
                          leading: Text(country.flag,
                              style: const TextStyle(fontSize: 28)),
                          title: Text(country.name,
                              style:
                              const TextStyle(fontWeight: FontWeight.w600)),
                          trailing: Text(country.dialCode,
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.primary)),
                          onTap: () {
                            setState(() {
                              _selectedCountry = country;
                            });
                            Navigator.pop(context);
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  // ===========================================================================
  // STAGE 1 & 2: EMAIL
  // ===========================================================================
  Future<void> _sendEmailOtp() async {
    if (_isBusy) return;
    final cleanEmail = _emailController.text.trim().toLowerCase();

    final domainValidation = EmailDomainValidator.validate(cleanEmail);
    if (!domainValidation.isValid) {
      setState(() {
        _emailError = domainValidation.errorMessage;
        _bannerError = null;
      });
      return;
    }

    // Instant 0ms transition to OTP screen while Cloud Function sends email in background
    _emailOtpController.clear();
    _transitionToStage(CollegeAdminAuthStage.emailOtpVerification);
    setState(() {
      _emailError = null;
      _bannerError = null;
      _bannerInfo = 'Sending verification code to $cleanEmail...';
      _emailResendCount = 0;
      _failedVerificationCount = 0;
      _isBusy = false;
    });
    _startCooldownTimer(60);

    // Frame-safe focus request preventing keyboard dismissal bugs
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        FocusScope.of(context).requestFocus(_emailOtpFocusNode);
        SystemChannels.textInput.invokeMethod('TextInput.show');
      }
    });

    unawaited(_emailService.sendEmailOtp(cleanEmail).then((_) {
      if (!mounted) return;
      if (_stage == CollegeAdminAuthStage.emailOtpVerification) {
        setState(() {
          _bannerInfo = 'Verification code sent to $cleanEmail.';
          _bannerError = null;
        });
      }
    }).catchError((Object e) {
      if (!mounted) return;
      _cooldownTimer?.cancel();
      _transitionToStage(CollegeAdminAuthStage.emailEntry);
      setState(() {
        _resendSeconds = 0;
        _isBusy = false;
        _bannerError = e.toString().replaceFirst('Exception: ', '');
        _bannerInfo = null;
      });
    }));
  }

  Future<void> _resendEmailOtp() async {
    if (_isBusy || _resendSeconds > 0) return;
    setState(() {
      _isBusy = true;
      _bannerError = null;
      _bannerInfo = null;
    });

    try {
      await _emailService
          .sendEmailOtp(_emailController.text.trim().toLowerCase());
      if (!mounted) return;
      _emailResendCount++;
      setState(() {
        _isBusy = false;
        _emailOtpController.clear();
        if (_emailResendCount >= 2) {
          _bannerError =
          "Didn't receive the OTP? Double-check your email address and spam folder.";
          _bannerInfo = null;
        } else {
          _bannerError = null;
          _bannerInfo = 'A new verification code has been dispatched.';
        }
      });
      _startCooldownTimer(60);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isBusy = false;
        _bannerError = e.toString().replaceFirst('Exception: ', '');
        _bannerInfo = null;
      });
    }
  }

  Future<void> _verifyEmailOtp() async {
    if (_isBusy || _lockoutSeconds > 0) return;
    final code = _emailOtpController.text.trim();

    if (code.length != 6) {
      setState(() {
        _bannerError = 'Please enter the complete 6-digit verification code.';
      });
      return;
    }

    setState(() {
      _isBusy = true;
      _bannerError = null;
      _bannerInfo = null;
    });

    try {
      final verified = await _emailService.verifyOtp(code);
      if (!verified) {
        throw Exception('Invalid verification code.');
      }

      if (!mounted) return;
      _failedVerificationCount = 0;
      _transitionToStage(CollegeAdminAuthStage.passwordSetup);
    } catch (e) {
      if (!mounted) return;

      _failedVerificationCount++;
      if (_failedVerificationCount >= 2) {
        await _startLockoutTimer(120);
        if (!mounted) return;
        setState(() {
          _bannerError =
          'You entered a wrong OTP twice consecutively. You are temporarily stopped from going forward for ${_lockoutSeconds}s.';
          _emailOtpController.clear();
        });
      } else {
        setState(() {
          _bannerError =
          'Invalid verification code. Please check your email and try again.';
          _emailOtpController.clear();
        });
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) FocusScope.of(context).requestFocus(_emailOtpFocusNode);
        });
      }
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  // ===========================================================================
  // STAGE 3: PASSWORD SETUP
  // ===========================================================================
  String? _validatePasswordPolicy(String password) {
    if (password.length < 8) {
      return 'Password must be at least 8 characters long.';
    }
    if (!RegExp(r'[A-Za-z]').hasMatch(password) ||
        !RegExp(r'[0-9]').hasMatch(password)) {
      return 'Password must contain at least one letter and one number.';
    }
    return null;
  }

  Future<void> _submitPasswordSetup() async {
    if (_isBusy) return; // Throttled against rapid double taps
    final cleanEmail = _emailController.text.trim().toLowerCase();

    if (!_emailService.isEmailVerified ||
        _emailService.verifiedEmail != cleanEmail) {
      _transitionToStage(CollegeAdminAuthStage.emailEntry);
      setState(() {
        _bannerError = 'Please verify ownership of your official email first.';
      });
      return;
    }

    final password = _passwordController.text;
    final confirmPassword = _confirmPasswordController.text;

    final policyError = _validatePasswordPolicy(password);
    if (policyError != null) {
      setState(() {
        _passwordError = policyError;
        _confirmPasswordError = null;
      });
      return;
    }

    if (password != confirmPassword) {
      setState(() {
        _passwordError = null;
        _confirmPasswordError = 'Passwords do not match.';
      });
      return;
    }

    setState(() {
      _isBusy = true;
      _passwordError = null;
      _confirmPasswordError = null;
      _bannerError = null;
      _bannerInfo = null;
    });

    try {
      final user = await _authService.establishPasswordForVerifiedEmail(
        email: cleanEmail,
        password: password,
      );

      await DraftService.saveDraft({
        'uid': user.uid,
        'email': cleanEmail,
        'emailVerified': true,
        'phoneVerified': user.phoneNumber != null && user.phoneNumber!.isNotEmpty,
        if (user.phoneNumber != null && user.phoneNumber!.isNotEmpty)
          'phoneNumber': user.phoneNumber,
      });

      if (!mounted) return;
      _passwordController.clear();
      _confirmPasswordController.clear();

      if (user.phoneNumber != null && user.phoneNumber!.isNotEmpty) {
        _phoneService.markPhonePreVerified(user.phoneNumber!);
        setState(() => _isBusy = false);
        context.go(AppRoutes.collegeRegister);
        return;
      }

      _transitionToStage(CollegeAdminAuthStage.phoneEntry);
      setState(() => _isBusy = false);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isBusy = false;
        _bannerError = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  // ===========================================================================
  // STAGE 4 & 5: PHONE AUTHENTICATION
  // ===========================================================================
  Future<void> _sendPhoneOtp() async {
    if (_isBusy || _phoneService.isLoading) return;

    final globalPhone = _getFormattedGlobalPhone();
    final rawDigits =
    _phoneController.text.trim().replaceAll(RegExp(r'[^0-9]'), '');

    // Flexible subscriber digit range (7 to 15 digits)
    if (rawDigits.length < 7 || rawDigits.length > 15) {
      setState(() {
        _phoneError =
        'Please enter a valid phone number for ${_selectedCountry.name}.';
        _bannerError = null;
      });
      return;
    }

    setState(() {
      _phoneError = null;
      _bannerError = null;
      _bannerInfo = 'SMS verification code sent to $globalPhone.';
      _phoneResendCount = 0;
      _failedVerificationCount = 0;
      _isBusy = true;
    });

    _phoneOtpController.clear();
    _transitionToStage(CollegeAdminAuthStage.phoneOtpVerification);
    _startCooldownTimer(60);
    if (mounted) setState(() => _isBusy = false);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        FocusScope.of(context).requestFocus(_phoneOtpFocusNode);
        SystemChannels.textInput.invokeMethod('TextInput.show');
      }
    });

    await _phoneService.sendSmsOtp(
      phoneNumber: globalPhone,
      onCodeSent: (_) {},
      onAutoVerified: () async {
        await _handlePhoneVerificationSuccess();
      },
      onError: (err) {
        if (mounted) {
          setState(() {
            _bannerError = err;
            _bannerInfo = null;
            _cooldownTimer?.cancel();
            _resendSeconds = 0;
          });
        }
      },
    );
  }

  Future<void> _resendPhoneOtp() async {
    _phoneResendCount++;
    setState(() {
      _phoneOtpController.clear();
      if (_phoneResendCount >= 2) {
        _bannerError =
        "Don't get OTP? Once check your phone number and country code; they might not be correct.";
        _bannerInfo = null;
      } else {
        _bannerError = null;
        _bannerInfo = 'A new SMS verification code has been dispatched.';
      }
    });

    _startCooldownTimer(60);
    final globalPhone = _getFormattedGlobalPhone();

    await _phoneService.sendSmsOtp(
      phoneNumber: globalPhone,
      onCodeSent: (_) {},
      onAutoVerified: () async {
        await _handlePhoneVerificationSuccess();
      },
      onError: (err) {
        if (mounted) {
          setState(() {
            _bannerError = err;
            _bannerInfo = null;
            _cooldownTimer?.cancel();
            _resendSeconds = 0;
          });
        }
      },
    );
  }

  Future<void> _verifyPhoneOtp() async {
    if (_isBusy || _lockoutSeconds > 0) return;
    final globalPhone = _getFormattedGlobalPhone();

    final code = _phoneOtpController.text.trim();
    if (code.length != 6) {
      setState(() => _bannerError =
      'Please enter the complete 6-digit SMS verification code.');
      return;
    }

    setState(() {
      _isBusy = true;
      _bannerError = null;
    });

    try {
      final success = await _phoneService.verifyOtp(globalPhone, code);
      if (!success) {
        throw Exception('Invalid SMS verification code.');
      }

      if (!mounted) return;
      _failedVerificationCount = 0;
      await _handlePhoneVerificationSuccess();
    } catch (e) {
      if (!mounted) return;

      _failedVerificationCount++;
      if (_failedVerificationCount >= 2) {
        await _startLockoutTimer(120);
        if (!mounted) return;
        setState(() {
          _bannerError =
          'You entered a wrong OTP twice consecutively. You are temporarily stopped from going forward for ${_lockoutSeconds}s.';
          _phoneOtpController.clear();
        });
      } else {
        setState(() {
          _bannerError = e.toString().replaceFirst('Exception: ', '');
          _phoneOtpController.clear();
        });
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) FocusScope.of(context).requestFocus(_phoneOtpFocusNode);
        });
      }
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _handlePhoneVerificationSuccess() async {
    try {
      final user = fb.FirebaseAuth.instance.currentUser;
      if (user != null) {
        final verifiedEmail =
        (user.email ?? _emailController.text).trim().toLowerCase();
        final candidates = [
          _getSpacedPhoneForDraft(),
          _phoneService.verifiedPhone ?? '',
          user.phoneNumber ?? '',
        ];
        final spacedPhone = candidates.firstWhere(
              (p) => p.replaceAll(RegExp(r'[^0-9]'), '').length >= 7,
          orElse: () => _getSpacedPhoneForDraft(),
        );

        await DraftService.saveDraft({
          'uid': user.uid,
          'email': verifiedEmail,
          'emailVerified': true,
          'phoneNumber': spacedPhone,
          'phoneVerified': true,
          'verifiedAt': DateTime.now().millisecondsSinceEpoch,
        });

        // Refresh Auth metadata/token in background so route transition is instant
        unawaited(
          user.reload()
              .then((_) => user.getIdToken(true))
              .catchError((_) => null),
        );

        if (mounted) {
          context.go(
            AppRoutes.collegeRegister,
            extra: {
              'email': verifiedEmail,
              'phoneNumber': spacedPhone,
            },
          );
        }
        return;
      }
    } catch (e) {
      debugPrint('[ONBOARDING SYNC ERROR] $e');
    }

    if (mounted) {
      context.go(AppRoutes.collegeRegister);
    }
  }

  // ===========================================================================
  // UI BUILDERS
  // ===========================================================================
  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor:
      isDark ? const Color(0xFF0B1220) : const Color(0xFFF1F5F9),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final height = constraints.maxHeight;
            final horizontalPadding = width < 600 ? 20.0 : 32.0;

            return Center(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: EdgeInsets.symmetric(
                  horizontal: horizontalPadding,
                  vertical: 24.0,
                ),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: 540,
                    minHeight: math.max(0, height - 48),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Container(
                            decoration: BoxDecoration(
                              color: isDark
                                  ? Colors.white.withValues(alpha: 0.05)
                                  : Colors.white,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: isDark
                                    ? Colors.white.withValues(alpha: 0.1)
                                    : Colors.grey.shade300,
                              ),
                              boxShadow: isDark
                                  ? []
                                  : [
                                BoxShadow(
                                  color:
                                  Colors.black.withValues(alpha: 0.04),
                                  blurRadius: 8,
                                  offset: const Offset(0, 2),
                                )
                              ],
                            ),
                            child: IconButton(
                              onPressed: () {
                                if (context.canPop()) {
                                  context.pop();
                                } else {
                                  context.go(AppRoutes.roleSelection);
                                }
                              },
                              icon: const Icon(Icons.arrow_back_rounded,
                                  size: 20),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Text(
                              'Administrator Setup',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleLarge
                                  ?.copyWith(
                                fontWeight: FontWeight.w900,
                                letterSpacing: -0.3,
                                color: isDark
                                    ? Colors.white
                                    : const Color(0xFF0F172A),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 32),
                      _buildAnimatedTimeline(isDark),
                      const SizedBox(height: 32),
                      AnimatedSize(
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.easeInOut,
                        child: _bannerError != null
                            ? _buildBanner(
                          isDark: isDark,
                          icon: Icons.warning_amber_rounded,
                          color: AppColors.warning,
                          text: _bannerError!,
                        )
                            : const SizedBox.shrink(),
                      ),
                      AnimatedSize(
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.easeInOut,
                        child: _bannerInfo != null && _bannerError == null
                            ? _buildBanner(
                          isDark: isDark,
                          icon: Icons.check_circle_outline_rounded,
                          color: AppColors.success,
                          text: _bannerInfo!,
                        )
                            : const SizedBox.shrink(),
                      ),
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 400),
                        switchInCurve: Curves.easeOutCubic,
                        switchOutCurve: Curves.easeInCubic,
                        layoutBuilder: (currentChild, previousChildren) {
                          return Stack(
                            alignment: Alignment.topCenter,
                            children: <Widget>[
                              ...previousChildren,
                              if (currentChild != null) currentChild,
                            ],
                          );
                        },
                        transitionBuilder: (child, animation) {
                          return FadeTransition(
                            opacity: animation,
                            child: SlideTransition(
                              position: Tween<Offset>(
                                begin: const Offset(0.05, 0),
                                end: Offset.zero,
                              ).animate(animation),
                              child: child,
                            ),
                          );
                        },
                        child: _buildCurrentStageCard(isDark,
                            key: ValueKey(_stage)),
                      ),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildBanner({
    required bool isDark,
    required IconData icon,
    required Color color,
    required String text,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 24),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.12 : 0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                color: isDark
                    ? color
                    : (color == AppColors.warning
                    ? const Color(0xFF92400E)
                    : const Color(0xFF15803D)),
                fontWeight: FontWeight.w600,
                fontSize: 13.5,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAnimatedTimeline(bool isDark) {
    int activeIndex = 0;
    if (_stage == CollegeAdminAuthStage.passwordSetup) activeIndex = 1;
    if (_stage == CollegeAdminAuthStage.phoneEntry ||
        _stage == CollegeAdminAuthStage.phoneOtpVerification) {
      activeIndex = 2;
    }

    return Row(
      children: [
        _buildTimelineNode(
          index: 0,
          activeIndex: activeIndex,
          label: 'Email',
          icon: Icons.mark_email_read_rounded,
          isDark: isDark,
        ),
        _buildTimelineLine(isActive: activeIndex > 0, isDark: isDark),
        _buildTimelineNode(
          index: 1,
          activeIndex: activeIndex,
          label: 'Password',
          icon: Icons.lock_rounded,
          isDark: isDark,
        ),
        _buildTimelineLine(isActive: activeIndex > 1, isDark: isDark),
        _buildTimelineNode(
          index: 2,
          activeIndex: activeIndex,
          label: 'Phone',
          icon: Icons.smartphone_rounded,
          isDark: isDark,
        ),
      ],
    );
  }

  Widget _buildTimelineNode({
    required int index,
    required int activeIndex,
    required String label,
    required IconData icon,
    required bool isDark,
  }) {
    final isCompleted = index < activeIndex;
    final isActive = index == activeIndex;
    final isUpcoming = index > activeIndex;

    Color badgeColor;
    Color iconColor;
    if (isCompleted) {
      badgeColor = AppColors.success;
      iconColor = Colors.white;
    } else if (isActive) {
      badgeColor = AppColors.primary;
      iconColor = Colors.white;
    } else {
      badgeColor =
      isDark ? Colors.white.withValues(alpha: 0.05) : Colors.grey.shade200;
      iconColor = isDark ? Colors.white38 : Colors.grey.shade400;
    }

    return Column(
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 400),
          curve: Curves.easeOutCubic,
          height: 44,
          width: 44,
          decoration: BoxDecoration(
            color: badgeColor,
            shape: BoxShape.circle,
            boxShadow: [
              if (isActive)
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.3),
                  blurRadius: 12,
                  spreadRadius: 2,
                  offset: const Offset(0, 4),
                )
              else
                const BoxShadow(
                  color: Colors.transparent,
                  blurRadius: 0,
                  spreadRadius: 0,
                  offset: Offset.zero,
                ),
            ],
            border: isUpcoming
                ? Border.all(
              color: isDark ? Colors.white12 : Colors.grey.shade300,
              width: 1.5,
            )
                : null,
          ),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            transitionBuilder: (child, anim) =>
                ScaleTransition(scale: anim, child: child),
            child: Icon(
              isCompleted ? Icons.check_rounded : icon,
              key: ValueKey('${index}_$isCompleted'),
              color: iconColor,
              size: isCompleted ? 24 : 20,
            ),
          ),
        ),
        const SizedBox(height: 10),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight:
            isActive || isCompleted ? FontWeight.w800 : FontWeight.w600,
            color: isCompleted
                ? AppColors.success
                : isActive
                ? (isDark ? Colors.white : const Color(0xFF0F172A))
                : (isDark ? Colors.white38 : Colors.grey.shade500),
          ),
        ),
      ],
    );
  }

  Widget _buildTimelineLine({required bool isActive, required bool isDark}) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.only(bottom: 24, left: 8, right: 8),
        height: 3,
        decoration: BoxDecoration(
          color: isDark
              ? Colors.white.withValues(alpha: 0.05)
              : Colors.grey.shade200,
          borderRadius: BorderRadius.circular(2),
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            return AnimatedContainer(
              duration: const Duration(milliseconds: 500),
              curve: Curves.easeInOutCubic,
              alignment: Alignment.centerLeft,
              width: isActive ? constraints.maxWidth : 0,
              height: 3,
              decoration: BoxDecoration(
                color: AppColors.success,
                borderRadius: BorderRadius.circular(2),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildCurrentStageCard(bool isDark, {Key? key}) {
    return Container(
      key: key,
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.05)
              : Colors.grey.shade200,
        ),
        boxShadow: isDark
            ? [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.4),
            blurRadius: 20,
            offset: const Offset(0, 10),
          )
        ]
            : [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 20,
            offset: const Offset(0, 8),
          )
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: _buildStageContent(isDark),
      ),
    );
  }

  Widget _buildStageContent(bool isDark) {
    switch (_stage) {
      case CollegeAdminAuthStage.emailEntry:
        return _buildEmailEntryStage(isDark);
      case CollegeAdminAuthStage.emailOtpVerification:
        return _buildEmailOtpStage(isDark);
      case CollegeAdminAuthStage.passwordSetup:
        return _buildPasswordStage(isDark);
      case CollegeAdminAuthStage.phoneEntry:
        return _buildPhoneEntryStage(isDark);
      case CollegeAdminAuthStage.phoneOtpVerification:
        return _buildPhoneOtpStage(isDark);
    }
  }

  Widget _buildEmailEntryStage(bool isDark) {
    return Padding(
      padding: const EdgeInsets.all(32.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildStageHero(Icons.domain_verification_rounded, isDark),
          const SizedBox(height: 24),
          Text(
            'Official College Email',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.5,
              color: isDark ? Colors.white : const Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Enter your institutional email address to verify authorization. Personal domains are blocked.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13.5,
              height: 1.5,
              color: isDark ? Colors.white60 : const Color(0xFF475569),
            ),
          ),
          const SizedBox(height: 32),
          AppTextField(
            controller: _emailController,
            label: 'Institution Email Address',
            hint: 'registrar@college.ac.in',
            keyboardType: TextInputType.emailAddress,
            prefixIcon: const Icon(Icons.email_outlined),
            errorText: _emailError,
            inputFormatters: [FilteringTextInputFormatter.deny(RegExp(r'\s'))],
            onChanged: (val) {
              if (_emailError != null) {
                setState(() => _emailError = null);
              }
            },
          ),
          const SizedBox(height: 24),
          AppButton(
            label: 'Send Verification OTP',
            icon: Icons.send_rounded,
            isFullWidth: true,
            height: 54,
            isLoading: _isBusy,
            onPressed: _sendEmailOtp,
          ),
          const SizedBox(height: 16),
          Center(
            child: TextButton(
              onPressed: () => context.push(AppRoutes.login),
              child: const Text('Already have an account? Sign In'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmailOtpStage(bool isDark) {
    final email = _emailController.text.trim();
    final isLockedOut = _lockoutSeconds > 0;

    return Padding(
      padding: const EdgeInsets.all(32.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildStageHero(
              isLockedOut
                  ? Icons.lock_clock_rounded
                  : Icons.mark_email_unread_rounded,
              isDark,
              isWarning: isLockedOut),
          const SizedBox(height: 24),
          Text(
            isLockedOut ? 'Temporarily Locked' : 'Enter Verification Code',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.5,
              color: isDark ? Colors.white : const Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 10),
          RichText(
            textAlign: TextAlign.center,
            text: TextSpan(
              style: TextStyle(
                fontSize: 13.5,
                height: 1.5,
                color: isDark ? Colors.white60 : const Color(0xFF475569),
              ),
              children: [
                const TextSpan(text: 'We sent a 6-digit code to '),
                TextSpan(
                  text: email,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white : Colors.black87,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 32),
          _buildOtpInputBoxes(
            controller: _emailOtpController,
            focusNode: _emailOtpFocusNode,
            isDark: isDark,
            isLocked: isLockedOut,
            onCompleted: _verifyEmailOtp,
          ),
          const SizedBox(height: 28),
          AppButton(
            label: isLockedOut
                ? 'Locked out (${_lockoutSeconds}s)'
                : 'Verify Email',
            icon: isLockedOut ? Icons.lock_rounded : Icons.verified_outlined,
            isFullWidth: true,
            height: 54,
            isLoading: _isBusy,
            onPressed: isLockedOut ? null : _verifyEmailOtp,
          ),
          const SizedBox(height: 16),
          Center(
            child: _resendSeconds > 0 || isLockedOut
                ? Text(
              isLockedOut
                  ? 'Please wait before trying again.'
                  : 'Resend code in ${_resendSeconds}s',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: isDark ? Colors.white54 : Colors.grey.shade500,
              ),
            )
                : TextButton.icon(
              onPressed: _isBusy ? null : _resendEmailOtp,
              icon: const Icon(Icons.refresh_rounded, size: 16),
              label: const Text('Resend Verification OTP'),
            ),
          ),
          const SizedBox(height: 8),
          Center(
            child: TextButton(
              onPressed: _isBusy || isLockedOut
                  ? null
                  : () {
                _emailService.reset();
                _emailOtpController.clear();
                _transitionToStage(CollegeAdminAuthStage.emailEntry);
              },
              child: const Text('Wrong email? Change Address'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPasswordStage(bool isDark) {
    return Padding(
      padding: const EdgeInsets.all(32.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildStageHero(Icons.shield_outlined, isDark),
          const SizedBox(height: 24),
          Text(
            'Secure Your Account',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.5,
              color: isDark ? Colors.white : const Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Create a password to secure your administrator workspace.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13.5,
              height: 1.5,
              color: isDark ? Colors.white60 : const Color(0xFF475569),
            ),
          ),
          const SizedBox(height: 32),
          AppTextField(
            controller: _passwordController,
            label: 'Create Password',
            hint: 'Min. 8 characters (letters & numbers)',
            obscureText: _obscurePassword,
            errorText: _passwordError,
            prefixIcon: const Icon(Icons.lock_outline_rounded),
            suffixIcon: IconButton(
              icon: Icon(
                _obscurePassword
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
              ),
              onPressed: () =>
                  setState(() => _obscurePassword = !_obscurePassword),
            ),
            onChanged: (_) {
              if (_passwordError != null) setState(() => _passwordError = null);
            },
          ),
          const SizedBox(height: 16),
          AppTextField(
            controller: _confirmPasswordController,
            label: 'Confirm Password',
            hint: 'Re-enter your password',
            obscureText: _obscureConfirmPassword,
            errorText: _confirmPasswordError,
            prefixIcon: const Icon(Icons.lock_reset_rounded),
            suffixIcon: IconButton(
              icon: Icon(
                _obscureConfirmPassword
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
              ),
              onPressed: () => setState(
                      () => _obscureConfirmPassword = !_obscureConfirmPassword),
            ),
            onChanged: (_) {
              if (_confirmPasswordError != null) {
                setState(() => _confirmPasswordError = null);
              }
            },
          ),
          const SizedBox(height: 32),
          AppButton(
            label: 'Save & Continue',
            icon: Icons.arrow_forward_rounded,
            isFullWidth: true,
            height: 54,
            isLoading: _isBusy,
            onPressed: _submitPasswordSetup,
          ),
          const SizedBox(height: 16),
          Center(
            child: TextButton(
              onPressed: _isBusy
                  ? null
                  : () {
                _emailService.reset();
                _passwordController.clear();
                _confirmPasswordController.clear();
                _emailOtpController.clear();
                _transitionToStage(CollegeAdminAuthStage.emailEntry);
              },
              child: const Text('Change Registered Email'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPhoneEntryStage(bool isDark) {
    return Padding(
      padding: const EdgeInsets.all(32.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildStageHero(Icons.phone_iphone_rounded, isDark),
          const SizedBox(height: 24),
          Text(
            'Office Phone Setup',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.5,
              color: isDark ? Colors.white : const Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Select your country and enter your official office phone number to receive an SMS verification code.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13.5,
              height: 1.5,
              color: isDark ? Colors.white60 : const Color(0xFF475569),
            ),
          ),
          const SizedBox(height: 32),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 115,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Country',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: isDark
                            ? AppColors.textSecondaryDark
                            : AppColors.textSecondaryLight,
                      ),
                    ),
                    const SizedBox(height: 4),
                    InkWell(
                      onTap: _showCountryPicker,
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        height: 48,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isDark
                                ? AppColors.borderDark
                                : AppColors.borderLight,
                          ),
                          color: isDark
                              ? AppColors.surfaceDark
                              : AppColors.backgroundLight,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(_selectedCountry.flag,
                                style: const TextStyle(fontSize: 18)),
                            const SizedBox(width: 4),
                            Text(
                              _selectedCountry.dialCode,
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 13,
                                color: isDark
                                    ? Colors.white
                                    : const Color(0xFF0F172A),
                              ),
                            ),
                            Icon(Icons.arrow_drop_down_rounded,
                                color: isDark
                                    ? Colors.white70
                                    : Colors.grey.shade600,
                                size: 20),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: AppTextField(
                  controller: _phoneController,
                  label: 'Phone Number',
                  hint: 'Enter official phone number',
                  keyboardType: TextInputType.phone,
                  errorText: _phoneError,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(15),
                  ],
                  onChanged: (val) {
                    _phoneService.invalidateIfChanged(val);
                    if (_phoneError != null) {
                      setState(() {
                        _phoneError = null;
                      });
                    }
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          AppButton(
            label: 'Send SMS OTP',
            icon: Icons.sms_outlined,
            isFullWidth: true,
            height: 54,
            isLoading: _isBusy,
            onPressed: _sendPhoneOtp,
          ),
        ],
      ),
    );
  }

  Widget _buildPhoneOtpStage(bool isDark) {
    final globalPhone = _getFormattedGlobalPhone();
    final isLockedOut = _lockoutSeconds > 0;

    return Padding(
      padding: const EdgeInsets.all(32.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildStageHero(
              isLockedOut ? Icons.lock_clock_rounded : Icons.message_rounded,
              isDark,
              isWarning: isLockedOut),
          const SizedBox(height: 24),
          Text(
            isLockedOut ? 'Temporarily Locked' : 'Enter SMS Code',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.5,
              color: isDark ? Colors.white : const Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 10),
          RichText(
            textAlign: TextAlign.center,
            text: TextSpan(
              style: TextStyle(
                fontSize: 13.5,
                height: 1.5,
                color: isDark ? Colors.white60 : const Color(0xFF475569),
              ),
              children: [
                const TextSpan(text: 'We sent a 6-digit code to '),
                TextSpan(
                  text: globalPhone,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white : Colors.black87,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 32),
          _buildOtpInputBoxes(
            controller: _phoneOtpController,
            focusNode: _phoneOtpFocusNode,
            isDark: isDark,
            isLocked: isLockedOut,
            onCompleted: _verifyPhoneOtp,
          ),
          const SizedBox(height: 28),
          AppButton(
            label: isLockedOut
                ? 'Locked out (${_lockoutSeconds}s)'
                : 'Continue to College Registration',
            icon: isLockedOut
                ? Icons.lock_rounded
                : Icons.arrow_forward_rounded,
            isFullWidth: true,
            height: 54,
            isLoading: _isBusy,
            onPressed: isLockedOut ? null : _verifyPhoneOtp,
          ),
          const SizedBox(height: 16),
          Center(
            child: _resendSeconds > 0 || isLockedOut
                ? Text(
              isLockedOut
                  ? 'Please wait before trying again.'
                  : 'Resend SMS in ${_resendSeconds}s',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: isDark ? Colors.white54 : Colors.grey.shade500,
              ),
            )
                : TextButton.icon(
              onPressed: _isBusy ? null : _resendPhoneOtp,
              icon: const Icon(Icons.refresh_rounded, size: 16),
              label: const Text('Resend SMS Code'),
            ),
          ),
          const SizedBox(height: 8),
          Center(
            child: TextButton(
              onPressed: _isBusy || isLockedOut
                  ? null
                  : () {
                _phoneService.reset();
                _phoneOtpController.clear();
                _transitionToStage(CollegeAdminAuthStage.phoneEntry);
              },
              child: const Text('Wrong number? Change Phone'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStageHero(IconData icon, bool isDark, {bool isWarning = false}) {
    final color = isWarning ? AppColors.warning : AppColors.primary;

    return Center(
      child: Container(
        width: 80,
        height: 80,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: isDark
                ? [
              color.withValues(alpha: 0.2),
              color.withValues(alpha: 0.05)
            ]
                : [color.withValues(alpha: 0.1), color.withValues(alpha: 0.02)],
          ),
          shape: BoxShape.circle,
          border: Border.all(
            color: color.withValues(alpha: 0.3),
            width: 2,
          ),
        ),
        child: Icon(
          icon,
          size: 38,
          color: color,
        ),
      ),
    );
  }

  Widget _buildOtpInputBoxes({
    required TextEditingController controller,
    required FocusNode focusNode,
    required bool isDark,
    required bool isLocked,
    required VoidCallback onCompleted,
  }) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final text = controller.text;
        return Stack(
          children: [
            Positioned.fill(
              child: Opacity(
                opacity: 0,
                child: TextField(
                  controller: controller,
                  focusNode: focusNode,
                  enabled: !isLocked,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.done,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(6),
                  ],
                  onChanged: (val) {
                    if (val.length == 6) {
                      onCompleted();
                    }
                  },
                ),
              ),
            ),
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: isLocked
                  ? null
                  : () {
                FocusScope.of(context).requestFocus(focusNode);
                SystemChannels.textInput.invokeMethod('TextInput.show');
              },
              child: Row(
                children: List.generate(6, (index) {
                  final digit = index < text.length ? text[index] : '';
                  final isCurrent = !isLocked &&
                      focusNode.hasFocus &&
                      (index == text.length ||
                          (index == 5 && text.length == 6));

                  return Expanded(
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      height: 60,
                      margin: EdgeInsets.only(right: index == 5 ? 0 : 8),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          width: isCurrent ? 2 : 1,
                          color: isLocked
                              ? (isDark
                              ? Colors.red.withValues(alpha: 0.3)
                              : Colors.red.withValues(alpha: 0.2))
                              : isCurrent
                              ? AppColors.primary
                              : (isDark
                              ? Colors.white.withValues(alpha: 0.1)
                              : Colors.grey.shade300),
                        ),
                        color: isLocked
                            ? (isDark
                            ? Colors.red.withValues(alpha: 0.05)
                            : Colors.red.withValues(alpha: 0.02))
                            : isDark
                            ? Colors.white.withValues(
                            alpha: isCurrent ? 0.08 : 0.03)
                            : (isCurrent
                            ? AppColors.primary.withValues(alpha: 0.05)
                            : Colors.grey.shade50),
                        boxShadow: isCurrent
                            ? [
                          BoxShadow(
                            color: AppColors.primary
                                .withValues(alpha: 0.15),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          )
                        ]
                            : [],
                      ),
                      child: Text(
                        digit,
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w900,
                          color: isLocked
                              ? (isDark ? Colors.white54 : Colors.grey.shade400)
                              : isDark
                              ? Colors.white
                              : const Color(0xFF0F172A),
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ),
          ],
        );
      },
    );
  }
}