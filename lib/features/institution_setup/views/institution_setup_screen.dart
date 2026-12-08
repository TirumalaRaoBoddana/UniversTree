import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../models/user_model.dart';
import '../../../repositories/firebase_auth_repository.dart';
import '../../../routing/app_routes.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/app_scaffold.dart';
import '../../college_admin/controllers/hierarchy_management_controller.dart';
import '../controllers/institution_setup_controller.dart';

import 'steps/profile_review_step.dart';
import 'steps/courses_setup_step.dart';
import 'steps/departments_setup_step.dart';
import 'steps/sections_setup_step.dart';
import 'steps/review_activation_step.dart';

class InstitutionSetupScreen extends StatefulWidget {
  final String institutionId;

  const InstitutionSetupScreen({
    super.key,
    required this.institutionId,
  });

  @override
  State<InstitutionSetupScreen> createState() => _InstitutionSetupScreenState();
}

class _InstitutionSetupScreenState extends State<InstitutionSetupScreen> {
  InstitutionSetupController? _setupController;
  HierarchyManagementController? _hierarchyController;
  UserModel? _currentUser;
  bool _initializing = true;

  int _currentStepIndex = 0;

  @override
  void initState() {
    super.initState();
    _initControllers();
  }

  Future<void> _initControllers() async {
    try {
      final user = await FirebaseAuthRepository().getCurrentUser();
      if (user != null && user.collegeId.isNotEmpty) {
        if (mounted) {
          setState(() {
            _currentUser = user;
            _setupController = InstitutionSetupController(user.collegeId);
            _hierarchyController = HierarchyManagementController(user.collegeId);
            _initializing = false;
          });
        }
      } else {
        if (mounted) setState(() => _initializing = false);
      }
    } catch (_) {
      if (mounted) setState(() => _initializing = false);
    }
  }

  @override
  void dispose() {
    _setupController?.dispose();
    _hierarchyController?.dispose();
    super.dispose();
  }

  void _nextStep() {
    setState(() {
      if (_currentStepIndex < 5) _currentStepIndex++;
    });
  }

  void _previousStep() {
    setState(() {
      if (_currentStepIndex > 0) _currentStepIndex--;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_initializing) {
      return const AppScaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (_setupController == null || _hierarchyController == null) {
      return AppScaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text('Could not determine institution identity.'),
              AppSpacing.verticalMd,
              AppButton(
                label: 'Sign Out',
                onPressed: () => context.go(AppRoutes.welcome),
              ),
            ],
          ),
        ),
      );
    }

    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: _setupController!),
        ChangeNotifierProvider.value(value: _hierarchyController!),
      ],
      child: Consumer<InstitutionSetupController>(
        builder: (context, setupController, child) {
          final state = setupController.setupState;

          if (state != null && state.isCompleted) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              context.go(AppRoutes.collegeAdminDashboard);
            });
            return const AppScaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }

          return AppScaffold(
            appBar: AppBar(
              title: const Text('Campus Hierarchy Designer', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
              automaticallyImplyLeading: false,
              actions: [
                TextButton.icon(
                  onPressed: () => context.go(AppRoutes.welcome),
                  icon: const Icon(Icons.exit_to_app_rounded, size: 18, color: AppColors.primary),
                  label: const Text('Save & Exit', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
            body: Column(
              children: [
                _buildStepHeader(_currentStepIndex),
                Expanded(
                  child: _buildStepView(_currentStepIndex),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildStepHeader(int stepIndex) {
    final stepLabels = ['Overview', 'Profile', 'Courses', 'Departments', 'Sections', 'Finalize'];
    final progress = (stepIndex + 1) / 6;

    return Container(
      color: Theme.of(context).brightness == Brightness.dark ? AppColors.surfaceDark : Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Step ${stepIndex + 1} of 6: ${stepLabels[stepIndex]}',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.primary),
              ),
              Text(
                '${(progress * 100).toInt()}% Complete',
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textSecondaryLight),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(100),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 6,
              backgroundColor: AppColors.borderLight,
              valueColor: const AlwaysStoppedAnimation<Color>(AppColors.primary),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStepView(int stepIndex) {
    switch (stepIndex) {
      case 0:
        return _buildExecutiveWelcomeView();
      case 1:
        return ProfileReviewStep(onNext: _nextStep, onBack: _previousStep);
      case 2:
        return CoursesSetupStep(onNext: _nextStep, onBack: _previousStep);
      case 3:
        return DepartmentsSetupStep(onNext: _nextStep, onBack: _previousStep);
      case 4:
        return SectionsSetupStep(onNext: _nextStep, onBack: _previousStep);
      case 5:
        return ReviewActivationStep(onBack: _previousStep);
      default:
        return _buildExecutiveWelcomeView();
    }
  }

  Widget _buildExecutiveWelcomeView() {
    final collegeName = _currentUser?.displayName ?? 'Campus Institution';

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Hero Banner Card
          Container(
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF001F3F), Color(0xFF0A2540)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF001F3F).withValues(alpha: 0.3),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.success.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(100),
                        border: Border.all(color: AppColors.success.withValues(alpha: 0.5)),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.verified_rounded, color: AppColors.success, size: 14),
                          SizedBox(width: 6),
                          Text(
                            'PROVISIONED & VERIFIED',
                            style: TextStyle(
                              color: AppColors.success,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  collegeName,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Your official campus portal is live on Universtree. Complete the design of your academic hierarchy below to begin admitting faculty and students.',
                  style: TextStyle(
                    color: Color(0xFF94A3B8),
                    fontSize: 13.5,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),

          AppSpacing.verticalLg,

          const Text(
            'Your Hierarchy Blueprint',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          AppSpacing.verticalSm,

          // Interactive Roadmap Cards
          _buildBlueprintCard(
            index: '1',
            title: 'Academic Courses',
            subtitle: 'Define degree programs (Engineering, Arts & Science, Pre-University)',
            icon: Icons.school_rounded,
            color: const Color(0xFF2563EB),
          ),
          _buildBlueprintCard(
            index: '2',
            title: 'Departments',
            subtitle: 'Organize specialized faculties (Computer Science, ECE, Mathematics)',
            icon: Icons.domain_rounded,
            color: const Color(0xFF0D9488),
          ),
          _buildBlueprintCard(
            index: '3',
            title: 'Sections & Batches',
            subtitle: 'Structure student groups (Section A, Section B, 2026 Batch)',
            icon: Icons.class_rounded,
            color: const Color(0xFF7C3AED),
          ),
          _buildBlueprintCard(
            index: '4',
            title: 'HOD Appointments',
            subtitle: 'Invite department leaders and assign teaching responsibilities',
            icon: Icons.supervisor_account_rounded,
            color: const Color(0xFFD97706),
          ),

          AppSpacing.verticalXl,

          AppButton(
            label: 'Start Hierarchy Designer',
            icon: Icons.account_tree_rounded,
            isFullWidth: true,
            height: 54,
            onPressed: _nextStep,
          ),
        ],
      ),
    );
  }

  Widget _buildBlueprintCard({
    required String index,
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? Colors.white.withValues(alpha: 0.08) : Colors.grey.shade200,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          AppSpacing.horizontalMd,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(fontSize: 12, color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight),
                ),
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded, color: isDark ? Colors.white38 : Colors.grey.shade400),
        ],
      ),
    );
  }
}
