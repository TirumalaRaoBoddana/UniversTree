import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../routing/app_routes.dart';
import '../../../../widgets/app_button.dart';
import '../../../../widgets/app_card.dart';
import '../../controllers/campus_hierarchy_designer_controller.dart';

class StepReviewSave extends StatelessWidget {
  final VoidCallback onBack;

  const StepReviewSave({
    super.key,
    required this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<CampusHierarchyDesignerController>();
    final courses = controller.courses;
    final departments = controller.departments;
    final sections = controller.sections;
    final hods = controller.hods;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final totalHods = hods.values.where((h) => h.fullName.isNotEmpty).length;
    final totalInvitations = hods.values.where((h) => h.invitationStatus == 'pending').length;
    final canFinalize = courses.isNotEmpty && departments.isNotEmpty;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Step 6: Review & Finalize Campus Structure',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          AppSpacing.verticalXs,
          Text(
            'Review your complete campus hierarchy below. Once saved, your workspace will be fully launched.',
            style: TextStyle(color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight, fontSize: 13.5),
          ),
          AppSpacing.verticalLg,

          if (controller.errorMessage != null)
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
                  Expanded(child: Text(controller.errorMessage!, style: const TextStyle(color: AppColors.error, fontSize: 13))),
                ],
              ),
            ),

          // Statistics Overview Grid
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Structure Summary', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                AppSpacing.verticalMd,
                Row(
                  children: [
                    Expanded(child: _buildSummaryBox('Courses', '${courses.length}', Icons.school_rounded, AppColors.primary)),
                    const SizedBox(width: 8),
                    Expanded(child: _buildSummaryBox('Depts', '${departments.length}', Icons.domain_rounded, AppColors.secondary)),
                    const SizedBox(width: 8),
                    Expanded(child: _buildSummaryBox('Sections', '${sections.length}', Icons.class_rounded, AppColors.primary)),
                    const SizedBox(width: 8),
                    Expanded(child: _buildSummaryBox('HODs', '$totalHods', Icons.supervisor_account_rounded, AppColors.warning)),
                  ],
                ),
              ],
            ),
          ),

          AppSpacing.verticalLg,

          // Validation Warnings Card
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Validation Checks', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                AppSpacing.verticalSm,
                _buildCheckRow('Institution Profile Authenticated', true),
                _buildCheckRow('At least 1 Academic Course created', courses.isNotEmpty),
                _buildCheckRow('At least 1 Department created', departments.isNotEmpty),
                _buildCheckRow('All departments have designated HOD details', totalHods >= departments.length),
                _buildCheckRow('HOD Invitations Dispatched ($totalInvitations sent)', totalInvitations > 0),
              ],
            ),
          ),

          AppSpacing.verticalLg,

          // Action Buttons
          Row(
            children: [
              Expanded(
                child: AppButton(
                  label: 'Save Draft',
                  icon: Icons.save_outlined,
                  variant: AppButtonVariant.outline,
                  height: 50,
                  isLoading: controller.isSavingDraft,
                  onPressed: () => controller.saveDraft(),
                ),
              ),
              AppSpacing.horizontalMd,
              Expanded(
                child: AppButton(
                  label: 'Finalize & Launch Workspace',
                  icon: Icons.rocket_launch_rounded,
                  height: 50,
                  isLoading: controller.isLoading,
                  onPressed: canFinalize
                      ? () async {
                          await controller.saveFinalCampusStructure();
                          if (context.mounted && controller.errorMessage == null) {
                            context.go(AppRoutes.collegeAdminDashboard);
                          }
                        }
                      : null,
                ),
              ),
            ],
          ),

          AppSpacing.verticalMd,

          Center(
            child: TextButton.icon(
              onPressed: onBack,
              icon: const Icon(Icons.arrow_back_rounded, size: 16),
              label: const Text('Back to Configurations'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryBox(String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(height: 4),
          Text(value, style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: color)),
          Text(label, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.textSecondaryLight)),
        ],
      ),
    );
  }

  Widget _buildCheckRow(String title, bool isPass) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Row(
        children: [
          Icon(isPass ? Icons.check_circle_rounded : Icons.info_outline_rounded, color: isPass ? AppColors.success : AppColors.warning, size: 18),
          const SizedBox(width: 8),
          Expanded(child: Text(title, style: TextStyle(fontSize: 13, color: isPass ? AppColors.textPrimaryLight : AppColors.textSecondaryLight))),
        ],
      ),
    );
  }
}
