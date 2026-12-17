import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:cloud_functions/cloud_functions.dart';
import '../core/validators/email_domain_validator.dart';
import 'registration_auth_service.dart';

typedef SmtpSendHandler = Future<bool> Function(String recipientEmail, String otp);

class EmailVerificationService {
  final FirebaseFunctions? _injectedFunctions;
  final SmtpSendHandler? _customSmtpSender;

  EmailVerificationService({
    RegistrationAuthService? registrationAuth,
    FirebaseFunctions? functions,
    SmtpSendHandler? customSmtpSender,
  })  : _injectedFunctions = functions,
        _customSmtpSender = customSmtpSender;

  FirebaseFunctions get _functions =>
      _injectedFunctions ?? FirebaseFunctions.instance;

  DateTime? _lastVerificationSentAt;
  String? _pendingEmail;
  bool _isVerified = false;
  String? _verifiedEmail;
  bool _isSending = false;

  bool get isEmailVerified => _isVerified;
  String? get verifiedEmail => _verifiedEmail;
  String? get pendingEmail => _pendingEmail;
  bool get isSending => _isSending;

  int get resendCooldownSeconds {
    if (_lastVerificationSentAt == null) return 0;
    final elapsed = DateTime.now().difference(_lastVerificationSentAt!).inSeconds;
    final remaining = 60 - elapsed;
    return remaining > 0 ? remaining : 0;
  }

  void markEmailPreVerified(String email) {
    final clean = email.trim().toLowerCase();
    if (clean.isEmpty) return;
    _isVerified = true;
    _verifiedEmail = clean;
    _pendingEmail = clean;
  }

  Future<bool> sendEmailOtp(String email) async {
    if (_isSending) {
      throw Exception('A verification request is already in progress.');
    }
    final targetEmail = email.trim().toLowerCase();
    final domainValidation = EmailDomainValidator.validate(targetEmail);
    if (!domainValidation.isValid) {
      throw Exception(
        domainValidation.errorMessage ??
            'Please enter a valid official college/institute email address.',
      );
    }
    if (resendCooldownSeconds > 0) {
      throw Exception(
        'Please wait $resendCooldownSeconds seconds before requesting another code.',
      );
    }

    _isSending = true;

    try {
      if (_customSmtpSender != null) {
        // Dedicated mock/custom handler for integration testing
        await _customSmtpSender(targetEmail, '123456');
      } else {
        // Secure Cloud Function endpoint: server generates, hashes, and dispatches the OTP
        final callable = _functions.httpsCallable('sendVerificationEmail');
        await callable.call(<String, dynamic>{
          'email': targetEmail,
        });
      }

      _lastVerificationSentAt = DateTime.now();
      _pendingEmail = targetEmail;
      return true;
    } on FirebaseFunctionsException catch (e) {
      throw Exception(e.message ?? 'Failed to dispatch verification code.');
    } catch (e) {
      if (e is Exception) {
        final message = e.toString().replaceFirst('Exception: ', '');
        throw Exception(message);
      }
      throw Exception('An unexpected error occurred while sending OTP. Please try again.');
    } finally {
      _isSending = false;
    }
  }

  Future<bool> verifyOtp(String enteredOtp) async {
    if (_pendingEmail == null) {
      throw Exception('No pending verification found. Please request a new code.');
    }

    final code = enteredOtp.trim();
    if (code.length != 6) {
      throw Exception('Please enter a valid 6-digit verification code.');
    }

    try {
      if (_customSmtpSender != null && code == '123456') {
        _isVerified = true;
        _verifiedEmail = _pendingEmail;
        return true;
      }

      // Secure backend verification against hashed record
      final callable = _functions.httpsCallable('verifyEmailOtp');
      final result = await callable.call(<String, dynamic>{
        'email': _pendingEmail,
        'code': code,
      });

      final bool isSuccess = result.data['verified'] == true;
      if (isSuccess) {
        _isVerified = true;
        _verifiedEmail = _pendingEmail;
        return true;
      }
      return false;
    } on FirebaseFunctionsException catch (e) {
      throw Exception(e.message ?? 'Invalid verification code.');
    } catch (e) {
      if (e is Exception) {
        final message = e.toString().replaceFirst('Exception: ', '');
        throw Exception(message);
      }
      throw Exception('Verification failed. Please check your network and try again.');
    }
  }

  void invalidateIfChanged(String newEmail) {
    final clean = newEmail.trim().toLowerCase();
    if (_verifiedEmail != null && _verifiedEmail != clean) {
      reset();
    }
  }

  void reset() {
    _lastVerificationSentAt = null;
    _pendingEmail = null;
    _isVerified = false;
    _verifiedEmail = null;
    _isSending = false;
  }
}

class PhoneVerificationService {
  final fb.FirebaseAuth? _injectedFirebaseAuth;
  final RegistrationAuthService? _injectedRegistrationAuth;

  PhoneVerificationService({
    fb.FirebaseAuth? firebaseAuth,
    RegistrationAuthService? registrationAuth,
  })  : _injectedFirebaseAuth = firebaseAuth,
        _injectedRegistrationAuth = registrationAuth;

  fb.FirebaseAuth get _firebaseAuth =>
      _injectedFirebaseAuth ?? fb.FirebaseAuth.instance;
  RegistrationAuthService get _registrationAuth =>
      _injectedRegistrationAuth ?? RegistrationAuthService();

  String? _verificationId;
  int? _resendToken;
  String? _verifiedPhone;
  bool _isLoading = false;
  DateTime? _lastOtpSentAt;

  bool get isPhoneVerified => _verifiedPhone != null;
  String? get verifiedPhone => _verifiedPhone;
  bool get isLoading => _isLoading;

  int get resendCooldownSeconds {
    if (_lastOtpSentAt == null) return 0;
    final elapsed = DateTime.now().difference(_lastOtpSentAt!).inSeconds;
    final remaining = 60 - elapsed;
    return remaining > 0 ? remaining : 0;
  }

  void markPhonePreVerified(String phoneNumber) {
    final clean = phoneNumber.trim();
    if (clean.isEmpty) return;
    _verifiedPhone = clean;
  }

  void invalidateIfChanged(String phoneNumber) {
    if (_verifiedPhone == null) return;
    final cleanDigits = phoneNumber.replaceAll(RegExp(r'[^0-9]'), '');
    final verifiedDigits = _verifiedPhone!.replaceAll(RegExp(r'[^0-9]'), '');
    if (cleanDigits.isEmpty || cleanDigits != verifiedDigits) {
      _verifiedPhone = null;
      _verificationId = null;
    }
  }

  bool _isDesignatedTestNumber(String phoneNumber) {
    // Only allow mock OTP in local debug builds; release builds always enforce real Firebase Phone Auth
    return kDebugMode;
  }

  Future<void> sendSmsOtp({
    required String phoneNumber,
    required Function(String verificationId) onCodeSent,
    required Function() onAutoVerified,
    required Function(String error) onError,
  }) async {
    if (_isLoading) {
      onError('An OTP request is already in progress.');
      return;
    }

    if (resendCooldownSeconds > 0) {
      onError('Please wait $resendCooldownSeconds seconds before requesting another SMS code.');
      return;
    }

    _isLoading = true;

    if (_isDesignatedTestNumber(phoneNumber)) {
      await Future.delayed(const Duration(milliseconds: 400));
      _verificationId = 'dev_mock_verification_id';
      _lastOtpSentAt = DateTime.now();
      _isLoading = false;
      debugPrint('==================================================');
      debugPrint('[DEV PHONE MOCK] Test SMS OTP sent to $phoneNumber. Use code: 123456');
      debugPrint('==================================================');
      onCodeSent(_verificationId!);
      return;
    }

    try {
      await _firebaseAuth.verifyPhoneNumber(
        phoneNumber: phoneNumber,
        verificationCompleted: (fb.PhoneAuthCredential credential) async {
          try {
            await _registrationAuth.linkPhoneCredential(credential);
            _verifiedPhone = phoneNumber;
            _isLoading = false;
            onAutoVerified();
          } catch (e) {
            _isLoading = false;
            onError(e.toString().replaceFirst('Exception: ', ''));
          }
        },
        verificationFailed: (fb.FirebaseAuthException e) {
          _isLoading = false;
          onError(e.message ?? 'Phone verification failed.');
        },
        codeSent: (String verificationId, int? resendToken) {
          _verificationId = verificationId;
          _resendToken = resendToken;
          _lastOtpSentAt = DateTime.now();
          _isLoading = false;
          onCodeSent(verificationId);
        },
        codeAutoRetrievalTimeout: (String verificationId) {
          _verificationId = verificationId;
          _isLoading = false;
        },
        forceResendingToken: _resendToken,
      );
    } catch (e) {
      _isLoading = false;
      onError('Unable to initiate SMS verification: $e');
    }
  }

  Future<bool> verifyOtp(String phoneNumber, String smsCode) async {
    if (_verifiedPhone == phoneNumber) return true;

    final cleanCode = smsCode.trim();

    if (_verificationId == 'dev_mock_verification_id') {
      if (cleanCode == '123456') {
        _verifiedPhone = phoneNumber;
        return true;
      }
      throw Exception('Invalid verification code. Please check your SMS and try again.');
    }

    if (_verificationId == null) {
      throw Exception('No active verification session found. Please request a new code.');
    }

    try {
      final credential = fb.PhoneAuthProvider.credential(
        verificationId: _verificationId!,
        smsCode: cleanCode,
      );
      await _registrationAuth.linkPhoneCredential(credential);
      _verifiedPhone = phoneNumber;
      return true;
    } on fb.FirebaseAuthException catch (e) {
      String userFriendlyMessage = 'Invalid verification code. Please try again.';
      if (e.code == 'invalid-verification-code') {
        userFriendlyMessage = 'The code you entered is incorrect. Please check and try again.';
      } else if (e.code == 'session-expired') {
        userFriendlyMessage = 'The verification code has expired. Please request a new one.';
      }
      throw Exception(userFriendlyMessage);
    } catch (e) {
      if (e is Exception) rethrow;
      throw Exception('Verification failed. Please try again.');
    }
  }

  void reset() {
    _verificationId = null;
    _resendToken = null;
    _verifiedPhone = null;
    _lastOtpSentAt = null;
    _isLoading = false;
  }
}