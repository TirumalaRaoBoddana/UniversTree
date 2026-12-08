import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../widgets/app_button.dart';
import '../../../../widgets/app_card.dart';
import '../../../../widgets/app_text_field.dart';
import '../../../college_admin/controllers/hierarchy_management_controller.dart';

class CoursesSetupStep extends StatelessWidget {
  final VoidCallback onNext;
  final VoidCallback onBack;

  const CoursesSetupStep({
    super.key,
    required this.onNext,
    required this.onBack,
  });

  void _showAddCourseDialog(BuildContext context, HierarchyManagementController controller) {
    final nameCtrl = TextEditingController();
    final codeCtrl = TextEditingController();
    final descCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.school_rounded, color: AppColors.primary),
            SizedBox(width: 8),
            Text('Create Academic Course'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppTextField(controller: nameCtrl, label: 'Course Name', hint: 'e.g. Engineering, Arts & Science'),
            AppSpacing.verticalMd,
            AppTextField(controller: codeCtrl, label: 'Course Code', hint: 'e.g. ENG, ARTS, PUC'),
            AppSpacing.verticalMd,
            AppTextField(controller: descCtrl, label: 'Description', hint: 'Optional description'),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () {
              if (nameCtrl.text.isNotEmpty && codeCtrl.text.isNotEmpty) {
                controller.addCourse(
                  name: nameCtrl.text,
                  code: codeCtrl.text,
                  description: descCtrl.text,
                );
                Navigator.pop(ctx);
              }
            },
            child: const Text('Create Course', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<HierarchyManagementController>();
    final courses = controller.courses;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Step 2: Academic Courses', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                  AppSpacing.verticalXs,
                  Text('Define primary course categories for your campus.', style: TextStyle(color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight, fontSize: 13)),
                ],
              ),
              AppButton(
                label: 'Add Course',
                icon: Icons.add_rounded,
                height: 38,
                onPressed: () => _showAddCourseDialog(context, controller),
              ),
            ],
          ),
          AppSpacing.verticalLg,
          Expanded(
            child: courses.isEmpty
                ? AppCard(
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.1),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.school_outlined, size: 48, color: AppColors.primary),
                          ),
                          AppSpacing.verticalMd,
                          const Text('No courses added yet.', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                          AppSpacing.verticalXs,
                          const Text('Add courses like "Engineering", "Arts & Science", or "Pre-University".', textAlign: TextAlign.center, style: TextStyle(fontSize: 13, color: AppColors.textSecondaryLight)),
                          AppSpacing.verticalLg,
                          AppButton(
                            label: 'Add First Course',
                            icon: Icons.add_rounded,
                            onPressed: () => _showAddCourseDialog(context, controller),
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView.builder(
                    itemCount: courses.length,
                    itemBuilder: (context, index) {
                      final course = courses[index];
                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: isDark ? AppColors.surfaceDark : Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: isDark ? Colors.white10 : Colors.grey.shade200),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 42,
                              height: 42,
                              decoration: BoxDecoration(
                                color: AppColors.primary.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(Icons.account_balance_rounded, color: AppColors.primary, size: 22),
                            ),
                            AppSpacing.horizontalMd,
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('${course.name} (${course.code})', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                                  const SizedBox(height: 2),
                                  Text(course.description.isNotEmpty ? course.description : 'Active Course Category', style: const TextStyle(fontSize: 12, color: AppColors.textSecondaryLight)),
                                ],
                              ),
                            ),
                            const Icon(Icons.check_circle_rounded, color: AppColors.success, size: 20),
                          ],
                        ),
                      );
                    },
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
                  label: 'Continue',
                  height: 48,
                  onPressed: courses.isNotEmpty ? onNext : null,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
