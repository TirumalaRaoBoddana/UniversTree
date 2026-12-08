import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../repositories/hierarchy_management_repository.dart';
import '../../../routing/app_routes.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/app_card.dart';
import '../../../widgets/app_scaffold.dart';
import '../../../widgets/app_text_field.dart';

class HodInvitationAcceptancePage extends StatefulWidget {
  final String? invitationId;
  final String? token;

  const HodInvitationAcceptancePage({
    super.key,
    this.invitationId,
    this.token,
  });

  @override
  State<HodInvitationAcceptancePage> createState() => _HodInvitationAcceptancePageState();
}

class _HodInvitationAcceptancePageState extends State<HodInvitationAcceptancePage> {
  final HierarchyManagementRepository _repository = FirebaseHierarchyManagementRepository();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController = TextEditingController();

  int _stage = 0; // 0: Verifying, 1: Details & Set Password, 2: Success, 3: Error
  bool _isLoading = false;
  bool _obscurePassword = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _verifyLink();
  }

  void _verifyLink() {
    if (widget.invitationId == null || widget.invitationId!.isEmpty || widget.token == null || widget.token!.isEmpty) {
      setState(() {
        _stage = 3;
        _errorMessage = 'This invitation link is invalid or incomplete.';
      });
    } else {
      Future.delayed(const Duration(milliseconds: 600), () {
        if (mounted) setState(() => _stage = 1);
      });
    }
  }

  @override
  void dispose() {
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _handleAccept() async {
    final password = _passwordController.text;
    final confirmPassword = _confirmPasswordController.text;

    if (password.length < 8) {
      setState(() => _errorMessage = 'Password must be at least 8 characters long.');
      return;
    }

    if (password != confirmPassword) {
      setState(() => _errorMessage = 'Passwords do not match.');
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      await _repository.acceptFacultyInvitation(
        invitationId: widget.invitationId!,
        token: widget.token!,
        password: password,
      );

      if (mounted) {
        setState(() {
          _isLoading = false;
          _stage = 2; // Success
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = e.toString().replaceAll('Exception: ', '');
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      appBar: AppBar(
        title: const Text('HOD Appointment Acceptance'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => context.go(AppRoutes.welcome),
        ),
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: _buildStageContent(),
          ),
        ),
      ),
    );
  }

  Widget _buildStageContent() {
    switch (_stage) {
      case 0:
        return const Column(
          children: [
            CircularProgressIndicator(),
            AppSpacing.verticalMd,
            Text('Verifying invitation link...', style: TextStyle(fontWeight: FontWeight.bold)),
          ],
        );

      case 1: // Accept & Set Password
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.workspace_premium_rounded, size: 48, color: AppColors.primary),
            ),
            AppSpacing.verticalLg,
            const Text(
              'Head of Department Invitation',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            AppSpacing.verticalSm,
            const Text(
              'You have been officially invited to serve as Head of Department on Universtree.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textSecondaryLight, fontSize: 13.5),
            ),
            AppSpacing.verticalLg,

            if (_errorMessage != null)
              Container(
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.error.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.error.withValues(alpha: 0.3)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.error_outline_rounded, color: AppColors.error),
                    const SizedBox(width: 8),
                    Expanded(child: Text(_errorMessage!, style: const TextStyle(color: AppColors.error, fontSize: 13))),
                  ],
                ),
              ),

            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Appointment Privileges', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                  AppSpacing.verticalSm,
                  _buildPrivilegeRow('Department Faculty Directory Management'),
                  _buildPrivilegeRow('Subject & Section Teaching Assignments'),
                  _buildPrivilegeRow('Faculty Invitations within Authorized Department'),
                ],
              ),
            ),

            AppSpacing.verticalLg,

            AppTextField(
              controller: _passwordController,
              label: 'Create Account Password',
              hint: 'At least 8 characters',
              obscureText: _obscurePassword,
              prefixIcon: const Icon(Icons.lock_outline_rounded),
              suffixIcon: IconButton(
                icon: Icon(_obscurePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
              ),
            ),
            AppSpacing.verticalMd,
            AppTextField(
              controller: _confirmPasswordController,
              label: 'Confirm Password',
              hint: 'Re-enter your password',
              obscureText: _obscurePassword,
              prefixIcon: const Icon(Icons.lock_reset_rounded),
            ),

            AppSpacing.verticalXl,

            AppButton(
              label: 'Accept & Activate Account',
              icon: Icons.check_circle_rounded,
              height: 50,
              isLoading: _isLoading,
              onPressed: _handleAccept,
            ),
          ],
        );

      case 2: // Success
        return Column(
          children: [
            const Icon(Icons.check_circle_rounded, size: 72, color: AppColors.success),
            AppSpacing.verticalLg,
            const Text(
              'Account Successfully Activated!',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            AppSpacing.verticalSm,
            const Text(
              'You are now registered as Head of Department on Universtree. Sign in to access your department portal.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textSecondaryLight),
            ),
            AppSpacing.verticalXl,
            AppButton(
              label: 'Sign In to Portal',
              isFullWidth: true,
              height: 50,
              onPressed: () => context.go(AppRoutes.login),
            ),
          ],
        );

      case 3: // Error State
      default:
        return Column(
          children: [
            const Icon(Icons.error_outline_rounded, size: 72, color: AppColors.error),
            AppSpacing.verticalLg,
            const Text(
              'Invitation Error',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            AppSpacing.verticalSm,
            Text(
              _errorMessage ?? 'This invitation link is invalid or expired. Please contact your college administrator.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textSecondaryLight),
            ),
            AppSpacing.verticalXl,
            AppButton(
              label: 'Return Home',
              isFullWidth: true,
              height: 50,
              onPressed: () => context.go(AppRoutes.welcome),
            ),
          ],
        );
    }
  }

  Widget _buildPrivilegeRow(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6.0),
      child: Row(
        children: [
          const Icon(Icons.check_circle_outline_rounded, color: AppColors.success, size: 16),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 12.5))),
        ],
      ),
    );
  }
}
