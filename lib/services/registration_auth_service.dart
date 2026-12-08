import 'package:firebase_auth/firebase_auth.dart' as fb;

class RegistrationAuthService {
  final fb.FirebaseAuth _auth;

  RegistrationAuthService({fb.FirebaseAuth? auth})
      : _auth = auth ?? fb.FirebaseAuth.instance;

  /// Ensures an active, non-anonymous Firebase Authentication session exists.
  /// Does NOT call signInAnonymously().
  Future<fb.User> ensureActiveSession() async {
    final currentUser = _auth.currentUser;
    if (currentUser != null && !currentUser.isAnonymous) {
      return currentUser;
    }
    throw Exception(
      'Security session expired or not yet established. Please authenticate with your official email and password first.',
    );
  }

  Future<void> ensureFreshSessionToken() async {
    final currentUser = _auth.currentUser;
    if (currentUser != null) {
      await currentUser.reload();
      await currentUser.getIdToken(true);
    }
  }

  /// Establishes the permanent password and creates or recovers the real non-anonymous
  /// Firebase user account after email ownership has been verified via SMTP OTP.
  Future<fb.User> establishPasswordForVerifiedEmail({
    required String email,
    required String password,
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    final currentUser = _auth.currentUser;

    try {
      // If a stale anonymous user exists from an older session, sign out first
      if (currentUser != null && currentUser.isAnonymous) {
        await _auth.signOut();
      }

      // If already signed in with this email
      if (_auth.currentUser != null &&
          !_auth.currentUser!.isAnonymous &&
          _auth.currentUser!.email?.trim().toLowerCase() == cleanEmail) {
        await _auth.currentUser!.updatePassword(password);
        await _auth.currentUser!.reload();
        return _auth.currentUser!;
      }

      // Create new real non-anonymous Firebase user account
      final credential = await _auth.createUserWithEmailAndPassword(
        email: cleanEmail,
        password: password,
      );
      final user = credential.user;
      if (user == null) {
        throw Exception('Failed to create administrator account.');
      }
      return user;
    } on fb.FirebaseAuthException catch (e) {
      if (e.code == 'email-already-in-use' ||
          e.code == 'credential-already-in-use') {
        // Recover existing account (e.g. returning rejected applicant)
        try {
          final existingCred = await _auth.signInWithEmailAndPassword(
            email: cleanEmail,
            password: password,
          );
          if (existingCred.user != null) {
            return existingCred.user!;
          }
        } on fb.FirebaseAuthException catch (signInErr) {
          if (signInErr.code == 'wrong-password' ||
              signInErr.code == 'invalid-credential') {
            throw Exception(
              'This official email is already registered with a different password. Please enter your existing password or use Forgot Password to recover your account.',
            );
          }
          throw Exception(
            'An account with this official email already exists. Please sign in with your existing password.',
          );
        }
      } else if (e.code == 'weak-password') {
        throw Exception(
          'The password provided is too weak. Please use a stronger password.',
        );
      }
      throw Exception(e.message ?? 'Failed to establish account password.');
    } catch (e) {
      if (e is Exception) rethrow;
      throw Exception('Unexpected error securing account: $e');
    }
  }

  /// Backward-compatible wrapper
  Future<fb.User> linkEmailPasswordCredential({
    required String email,
    required String password,
  }) async {
    return establishPasswordForVerifiedEmail(
      email: email,
      password: password,
    );
  }

  Future<void> linkPhoneCredential(fb.PhoneAuthCredential credential) async {
    final currentUser = _auth.currentUser;
    if (currentUser == null || currentUser.isAnonymous) {
      throw Exception(
        'No active administrator account found to link phone credential.',
      );
    }

    try {
      await currentUser.linkWithCredential(credential);
    } on fb.FirebaseAuthException catch (e) {
      if (e.code == 'provider-already-linked') {
        try {
          await currentUser.updatePhoneNumber(credential);
        } catch (_) {
          await currentUser.reload();
        }
      } else if (e.code == 'credential-already-in-use') {
        try {
          await currentUser.updatePhoneNumber(credential);
        } catch (_) {
          throw Exception(
            'This office phone number is already registered to another account. Please log in with your existing account or use a different number.',
          );
        }
      } else {
        throw Exception('Phone linking failed [${e.code}]: ${e.message}');
      }
    } catch (e) {
      throw Exception('Unexpected error linking phone identity: $e');
    }
  }

  Future<void> sendPasswordReset(String email) async {
    final cleanEmail = email.trim().toLowerCase();
    await _auth.sendPasswordResetEmail(email: cleanEmail);
  }

  Future<void> signOut() async {
    await _auth.signOut();
  }

  String? get currentUid => _auth.currentUser?.uid;
  bool get isAnonymous => _auth.currentUser?.isAnonymous ?? false;
}