import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../repositories/hierarchy_management_repository.dart';
import '../../../routing/app_routes.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/app_scaffold.dart';
import '../../../widgets/app_text_field.dart';

class AccountActivationScreen extends StatefulWidget {
  final String? invitationId;
  final String? token;
  final bool isFaculty;

  const AccountActivationScreen({
    super.key,
    this.invitationId,
    this.token,
    this.isFaculty = false,
  });

  @override
  State<AccountActivationScreen> createState() => _AccountActivationScreenState();
}

class _AccountActivationScreenState extends State<AccountActivationScreen> {
  final HierarchyManagementRepository _repository = FirebaseHierarchyManagementRepository();
  final TextEditingController _invitationIdController = TextEditingController();
  final TextEditingController _tokenController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController = TextEditingController();

  bool _isLoading = false;
  bool _isFetchingDetails = true;
  String? _errorMessage;
  String? _successMessage;
  String? _userEmail;
  String? _userName;

  @override
  void initState() {
    super.initState();
    if (widget.invitationId != null) {
      _invitationIdController.text = widget.invitationId!;
    }
    if (widget.token != null) {
      _tokenController.text = widget.token!;
    }
    _fetchInvitationDetails();
  }

  Future<void> _fetchInvitationDetails() async {
    if (widget.invitationId == null || widget.invitationId!.isEmpty) {
      setState(() => _isFetchingDetails = false);
      return;
    }

    try {
      final querySnapshot = await FirebaseFirestore.instance
          .collectionGroup(widget.isFaculty ? 'faculty_invitations' : 'admin_invitations')
          .where('id', isEqualTo: widget.invitationId)
          .limit(1)
          .get();

      if (querySnapshot.docs.isNotEmpty) {
        final data = querySnapshot.docs.first.data();
        setState(() {
          _userEmail = data['email'] as String?;
          _userName = data['full_name'] as String? ?? data['name'] as String?;
        });
      }
    } catch (e) {
      // Silently fail, user can still proceed with activation
      debugPrint('Failed to fetch invitation details: $e');
    } finally {
      if (mounted) {
        setState(() => _isFetchingDetails = false);
      }
    }
  }

  @override
  void dispose() {
    _invitationIdController.dispose();
    _tokenController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _handleActivation() async {
    final invitationId = _invitationIdController.text.trim();
    final token = _tokenController.text.trim();
    final password = _passwordController.text;
    final confirmPassword = _confirmPasswordController.text;

    if (invitationId.isEmpty || token.isEmpty) {
      setState(() => _errorMessage = 'Invitation ID and Activation Token are missing from the link.');
      return;
    }

    if (password.isEmpty || password.length < 6) {
      setState(() => _errorMessage = 'Password must be at least 6 characters long.');
      return;
    }

    if (password != confirmPassword) {
      setState(() => _errorMessage = 'Passwords do not match.');
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _successMessage = null;
    });

    try {
      if (widget.isFaculty) {
        await _repository.acceptFacultyInvitation(
          invitationId: invitationId,
          token: token,
          password: password,
        );
      } else {
        await _repository.acceptInstitutionInvitation(
          invitationId: invitationId,
          token: token,
          password: password,
        );
      }

      if (mounted) {
        setState(() {
          _isLoading = false;
          _successMessage = widget.isFaculty
              ? 'Faculty profile successfully activated! Please sign in to access your department.'
              : 'Administrator account successfully activated! Please sign in to setup your campus.';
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
    final title = widget.isFaculty ? 'Activate Faculty Account' : 'Activate Administrator Account';
    final subtitle = widget.isFaculty
        ? 'Confirm your invitation details below to activate your faculty profile.'
        : 'Confirm your invitation details below to activate your campus administrator workspace.';

    return AppScaffold(
      appBar: AppBar(
        title: Text(title),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => context.go(AppRoutes.welcome),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Center(
              child: Icon(
                Icons.mark_email_read_rounded,
                size: 64,
                color: AppColors.primary,
              ),
            ),
            AppSpacing.verticalLg,
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            AppSpacing.verticalSm,
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 14, color: AppColors.textSecondaryLight),
            ),
            AppSpacing.verticalXl,

            if (_errorMessage != null)
              Container(
                margin: const EdgeInsets.only(bottom: AppSpacing.lg),
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: AppColors.error.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.error.withValues(alpha: 0.3)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.error_outline_rounded, color: AppColors.error),
                    AppSpacing.horizontalSm,
                    Expanded(
                      child: Text(
                        _errorMessage!,
                        style: const TextStyle(color: AppColors.error, fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ),

            if (_successMessage != null)
              Container(
                margin: const EdgeInsets.only(bottom: AppSpacing.lg),
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: AppColors.success.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.success.withValues(alpha: 0.3)),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.check_circle_outline_rounded, color: AppColors.success),
                        AppSpacing.horizontalSm,
                        Expanded(
                          child: Text(
                            _successMessage!,
                            style: const TextStyle(color: AppColors.success, fontSize: 13, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                    ),
                    AppSpacing.verticalMd,
                    AppButton(
                      label: 'Proceed to Sign In',
                      isFullWidth: true,
                      onPressed: () => context.go(AppRoutes.login),
                    ),
                  ],
                ),
              )
            else if (_isFetchingDetails)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(32.0),
                  child: CircularProgressIndicator(),
                ),
              )
            else ...[
              if (_userName != null) ...[
                Text(
                  'Welcome, $_userName!',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.primary),
                  textAlign: TextAlign.center,
                ),
                AppSpacing.verticalLg,
              ],
              if (_userEmail != null) ...[
                AppTextField(
                  controller: TextEditingController(text: _userEmail),
                  label: 'College Email ID',
                  prefixIcon: const Icon(Icons.email_outlined),
                  enabled: false, 
                ),
                AppSpacing.verticalMd,
              ],
              AppTextField(
                controller: _passwordController,
                label: 'Set New Password',
                hint: 'Enter a strong password',
                prefixIcon: const Icon(Icons.lock_outline_rounded),
                obscureText: true,
              ),
              AppSpacing.verticalMd,
              AppTextField(
                controller: _confirmPasswordController,
                label: 'Confirm Password',
                hint: 'Re-enter your password',
                prefixIcon: const Icon(Icons.lock_reset_rounded),
                obscureText: true,
              ),
              AppSpacing.verticalXl,
              AppButton(
                label: 'Set Password & Activate Account',
                isFullWidth: true,
                isLoading: _isLoading,
                onPressed: _handleActivation,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
