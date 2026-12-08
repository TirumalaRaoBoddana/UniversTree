import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../widgets/app_button.dart';
import '../../../../widgets/app_card.dart';
import '../../../college_admin/controllers/hierarchy_management_controller.dart';
import '../../controllers/institution_setup_controller.dart';

class ReviewActivationStep extends StatelessWidget {
  final VoidCallback onBack;

  const ReviewActivationStep({
    super.key,
    required this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    final hierarchyController = context.watch<HierarchyManagementController>();
    final setupController = context.watch<InstitutionSetupController>();

    final courses = hierarchyController.courses;
    final departments = hierarchyController.departments;
    final sections = hierarchyController.sections;

    final canFinalize = courses.isNotEmpty && departments.isNotEmpty;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Step 5: Finalize Campus Design',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          AppSpacing.verticalXs,
          Text(
            'Review your academic hierarchy below. Finalizing will activate your campus workspace.',
            style: TextStyle(color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight, fontSize: 13),
          ),
          AppSpacing.verticalLg,
          Expanded(
            child: ListView(
              children: [
                _buildSummaryTile('Institutional Identity Verified', true, 'Domain & admin credentials authenticated.'),
                _buildSummaryTile('Academic Courses Defined', courses.isNotEmpty, '${courses.length} courses created.'),
                _buildSummaryTile('Departments Configured', departments.isNotEmpty, '${departments.length} departments created.'),
                _buildSummaryTile('Sections Configured', sections.isNotEmpty, '${sections.length} sections created.'),
                AppSpacing.verticalLg,
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.account_tree_rounded, color: AppColors.primary, size: 20),
                          SizedBox(width: 8),
                          Text('Campus Hierarchy Preview', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                        ],
                      ),
                      AppSpacing.verticalMd,
                      const Divider(),
                      AppSpacing.verticalSm,
                      ...courses.map((course) {
                        final courseDepts = departments.where((d) => d.courseId == course.id).toList();
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('🏛️ ${course.name} (${course.code})', style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary, fontSize: 14)),
                              ...courseDepts.map((d) {
                                final deptSecs = sections.where((s) => s.departmentId == d.id).toList();
                                return Padding(
                                  padding: const EdgeInsets.only(left: 16.0, top: 4.0),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text('└─ 🏢 ${d.name} (${d.code})', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                                      ...deptSecs.map((s) => Padding(
                                        padding: const EdgeInsets.only(left: 24.0, top: 2.0),
                                        child: Text('└── 📚 ${s.name} (${s.code})', style: TextStyle(fontSize: 12, color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight)),
                                      )),
                                    ],
                                  ),
                                );
                              }),
                            ],
                          ),
                        );
                      }),
                    ],
                  ),
                ),
              ],
            ),
          ),
          AppSpacing.verticalMd,
          Row(
            children: [
              Expanded(
                child: AppButton(
                  label: 'Back',
                  variant: AppButtonVariant.outline,
                  height: 48,
                  onPressed: onBack,
                ),
              ),
              AppSpacing.horizontalMd,
              Expanded(
                child: AppButton(
                  label: 'Finalize & Launch Workspace',
                  height: 48,
                  isLoading: setupController.isLoading,
                  onPressed: canFinalize ? () => setupController.completeSetup() : null,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryTile(String title, bool isDone, String subtitle) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(
        isDone ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
        color: isDone ? AppColors.success : AppColors.warning,
        size: 24,
      ),
      title: Text(title, style: TextStyle(fontWeight: isDone ? FontWeight.bold : FontWeight.normal, fontSize: 14)),
      subtitle: Text(subtitle, style: const TextStyle(fontSize: 12)),
    );
  }
}
