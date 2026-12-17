import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../routing/app_routes.dart';
import '../../../services/startup_resolver_service.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/app_text_field.dart';
import '../../../widgets/app_logo.dart';
import '../../../widgets/app_scaffold.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  bool _isLoading = false;
  bool _obscurePassword = true;
  String? _errorMessage;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _onSignIn() async {
    final email = _emailController.text.trim().toLowerCase();
    final password = _passwordController.text;

    if (email.isEmpty || password.isEmpty) {
      setState(() => _errorMessage =
      'Please enter your institutional email and password.');
      return;
    }

    setState(() {
      _errorMessage = null;
      _isLoading = true;
    });

    try {
      final credential = await fb.FirebaseAuth.instance
          .signInWithEmailAndPassword(email: email, password: password);
      final fbUser = credential.user;

      if (fbUser == null) {
        throw Exception('Could not establish session.');
      }

      // Guard against Platform Admins signing in on the mobile app
      final tokenResult = await fbUser.getIdTokenResult(true);
      final claims = tokenResult.claims ?? {};
      final roleClaim = claims['role'] as String?;
      if (roleClaim == 'platform_admin' ||
          roleClaim == 'super_admin' ||
          claims['platformAdmin'] == true) {
        await fb.FirebaseAuth.instance.signOut();
        if (mounted) {
          setState(() {
            _isLoading = false;
            _errorMessage =
            'Access Denied: Platform administrators must use the dedicated web console to sign in.';
          });
        }
        return;
      }

      // Resolve exact resume destination from Firestore & Auth state
      final destination =
      await StartupResolverService().resolveStartupDestination();

      if (!mounted) return;
      setState(() => _isLoading = false);

      if (destination == StartupDestination.error) {
        setState(() => _errorMessage =
        'Signed in, but could not load your account state. Please check your connection and try again.');
        return;
      }

      final route = StartupResolverService.routeForDestination(destination);
      context.go(route);
    } on fb.FirebaseAuthException catch (e) {
      if (!mounted) return;
      String message =
          'Invalid credentials. Please check your email and password.';
      if (e.code == 'too-many-requests') {
        message =
        'Too many failed attempts. Please wait a few minutes and try again.';
      } else if (e.code == 'network-request-failed') {
        message = 'Network error. Please check your internet connection.';
      } else if (e.code == 'user-disabled') {
        message = 'This account has been disabled. Please contact support.';
      }
      setState(() {
        _isLoading = false;
        _errorMessage = message;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage =
        'Unable to sign in right now. Please check your credentials and try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return AppScaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go(AppRoutes.welcome);
            }
          },
          tooltip: 'Back',
        ),
        title: const Text('Sign In'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Center(
          child: SingleChildScrollView(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const AppLogo(
                  iconSize: 52,
                  fontSize: 26,
                  showTagline: true,
                ),
                AppSpacing.verticalXl,

                if (_errorMessage != null) ...[
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.sm + 2),
                    decoration: BoxDecoration(
                      color: AppColors.error.withValues(alpha: 0.1),
                      borderRadius: AppRadius.borderMd,
                      border: Border.all(
                          color: AppColors.error.withValues(alpha: 0.3)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.error_outline_rounded,
                            color: AppColors.error, size: 18),
                        AppSpacing.horizontalSm,
                        Expanded(
                          child: Text(
                            _errorMessage!,
                            style: const TextStyle(
                                fontSize: 12, color: AppColors.error),
                          ),
                        ),
                      ],
                    ),
                  ),
                  AppSpacing.verticalLg,
                ],

                AppTextField(
                  controller: _emailController,
                  label: 'Institutional Email',
                  hint: 'registrar@college.ac.in',
                  keyboardType: TextInputType.emailAddress,
                  prefixIcon: const Icon(Icons.email_outlined, size: 20),
                ),
                AppSpacing.verticalMd,

                AppTextField(
                  controller: _passwordController,
                  label: 'Password',
                  hint: '••••••••',
                  obscureText: _obscurePassword,
                  prefixIcon: const Icon(Icons.lock_outline_rounded, size: 20),
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscurePassword
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                      size: 20,
                    ),
                    onPressed: () =>
                        setState(() => _obscurePassword = !_obscurePassword),
                  ),
                ),
                AppSpacing.verticalLg,

                AppButton(
                  label: 'Sign In to Campus',
                  isFullWidth: true,
                  isLoading: _isLoading,
                  onPressed: _onSignIn,
                ),

                AppSpacing.verticalXl,

                // Don't have an account option
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'Don\'t have an account? ',
                      style: TextStyle(
                        fontSize: 13,
                        color: isDark
                            ? AppColors.textSecondaryDark
                            : AppColors.textSecondaryLight,
                      ),
                    ),
                    GestureDetector(
                      onTap: () => context.push(AppRoutes.roleSelection),
                      child: Text(
                        'Get Started',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: isDark
                              ? AppColors.primaryLight
                              : AppColors.primary,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}