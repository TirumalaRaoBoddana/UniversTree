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
    final stages = controller.stages;
    final departments = controller.departments;
    final sections = controller.sections;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final requiredLeaders = controller.totalRequiredLeaders;
    final configuredLeaders = controller.configuredLeadersCount;
    final pendingInvitations = controller.pendingInvitationsCount;
    final hasDirectStages = stages.any((s) => !s.hasAcademicUnits);
    final canFinalize = courses.isNotEmpty && stages.isNotEmpty;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Step 7: Review & Finalize Campus Structure',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          AppSpacing.verticalXs,
          Text(
            'Review your complete campus hierarchy below. Once finalized, your structure will be saved atomically and your admin dashboard will launch.',
            style: TextStyle(
              color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
              fontSize: 13.5,
            ),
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
                  Expanded(
                    child: Text(
                      controller.errorMessage!,
                      style: const TextStyle(color: AppColors.error, fontSize: 13),
                    ),
                  ),
                ],
              ),
            ),

          // Statistics Overview Grid (responsive for all phone widths)
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Structure Summary', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                AppSpacing.verticalMd,
                Row(
                  children: [
                    Expanded(child: _buildSummaryBox('Programs', '${courses.length}', Icons.school_rounded, AppColors.primary, isDark)),
                    const SizedBox(width: 8),
                    Expanded(child: _buildSummaryBox('Stages', '${stages.length}', Icons.layers_rounded, AppColors.info, isDark)),
                    const SizedBox(width: 8),
                    Expanded(child: _buildSummaryBox('Depts', '${departments.length}', Icons.domain_rounded, AppColors.secondary, isDark)),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(child: _buildSummaryBox('Sections', '${sections.length}', Icons.class_rounded, AppColors.primary, isDark)),
                    const SizedBox(width: 8),
                    Expanded(child: _buildSummaryBox('Leaders', '$configuredLeaders/$requiredLeaders', Icons.supervisor_account_rounded, AppColors.warning, isDark)),
                    const SizedBox(width: 8),
                    Expanded(child: _buildSummaryBox('Invited', '$pendingInvitations', Icons.mail_outline_rounded, AppColors.success, isDark)),
                  ],
                ),
              ],
            ),
          ),

          AppSpacing.verticalLg,

          // Validation Checks Card
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Validation Checks', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                AppSpacing.verticalSm,
                _buildCheckRow('Institution Profile Authenticated', true, isDark),
                _buildCheckRow('At least 1 Academic Program created', courses.isNotEmpty, isDark),
                _buildCheckRow('At least 1 Program Stage created', stages.isNotEmpty, isDark),
                _buildCheckRow(
                  hasDirectStages && departments.isEmpty
                      ? 'Direct stage hierarchy configured (no sub-departments needed)'
                      : 'Academic units / departments configured (${departments.length})',
                  departments.isNotEmpty || hasDirectStages,
                  isDark,
                ),
                _buildCheckRow(
                  'Leadership details configured ($configuredLeaders of $requiredLeaders)',
                  requiredLeaders > 0 && configuredLeaders >= requiredLeaders,
                  isDark,
                ),
                _buildCheckRow(
                  pendingInvitations > 0
                      ? 'Leadership invitations dispatched ($pendingInvitations sent; any unsent will be sent on launch)'
                      : 'Unsent leadership invitations will be dispatched automatically on launch',
                  pendingInvitations > 0 || configuredLeaders > 0,
                  isDark,
                ),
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
                  onPressed: controller.isLoading
                      ? null
                      : () async {
                          final ok = await controller.saveDraft();
                          if (context.mounted && ok) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Draft saved successfully.'),
                                behavior: SnackBarBehavior.floating,
                              ),
                            );
                          }
                        },
                ),
              ),
              AppSpacing.horizontalMd,
              Expanded(
                child: AppButton(
                  label: 'Finalize & Launch',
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
              onPressed: controller.isLoading ? null : onBack,
              icon: const Icon(Icons.arrow_back_rounded, size: 16),
              label: const Text('Back to Invitations'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryBox(String label, String value, IconData icon, Color color, bool isDark) {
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
          Text(
            label,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.bold,
              color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCheckRow(String title, bool isPass, bool isDark) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(
              isPass ? Icons.check_circle_rounded : Icons.info_outline_rounded,
              color: isPass ? AppColors.success : AppColors.warning,
              size: 18,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              title,
              style: TextStyle(
                fontSize: 13,
                color: isPass
                    ? (isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight)
                    : (isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
