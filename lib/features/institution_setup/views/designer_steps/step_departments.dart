import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../widgets/app_button.dart';
import '../../../../widgets/app_text_field.dart';
import '../../controllers/campus_hierarchy_designer_controller.dart';

class StepDepartments extends StatelessWidget {
  final VoidCallback onNext;
  final VoidCallback onBack;

  const StepDepartments({
    super.key,
    required this.onNext,
    required this.onBack,
  });

  String _deriveCode(String name) {
    final clean = name.trim().replaceAll(RegExp(r'[^a-zA-Z0-9]'), '');
    if (clean.isEmpty) return 'DEP';
    if (clean.length <= 3) return clean.toUpperCase();
    return clean.substring(0, 3).toUpperCase();
  }

  void _showAddDepartmentDialog(BuildContext context, CampusHierarchyDesignerController controller, String courseId, String stageId) {
    final nameCtrl = TextEditingController();
    final codeCtrl = TextEditingController();

    final suggestions = ['Computer Science', 'Artificial Intelligence', 'Data Science', 'Electronics & Communication', 'Electrical Engineering', 'Mechanical Engineering', 'Civil Engineering', 'Mathematics', 'Physics', 'Chemistry', 'English', 'MPC', 'BiPC'];

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Row(
            children: [
              Icon(Icons.domain_rounded, color: AppColors.secondary),
              SizedBox(width: 8),
              Flexible(child: Text('Create Department', overflow: TextOverflow.ellipsis)),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Suggested Departments:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textSecondaryLight)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: suggestions.map((s) {
                    return ActionChip(
                      label: Text(s, style: const TextStyle(fontSize: 11)),
                      backgroundColor: AppColors.secondary.withValues(alpha: 0.08),
                      onPressed: () {
                        nameCtrl.text = s;
                        codeCtrl.text = _deriveCode(s);
                      },
                    );
                  }).toList(),
                ),
                AppSpacing.verticalMd,
                AppTextField(controller: nameCtrl, label: 'Department Name', hint: 'e.g. Computer Science'),
                AppSpacing.verticalMd,
                AppTextField(controller: codeCtrl, label: 'Department Code', hint: 'e.g. CSE'),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.secondary,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () {
                if (nameCtrl.text.isNotEmpty) {
                  controller.addDepartment(
                    courseId: courseId,
                    stageId: stageId,
                    name: nameCtrl.text,
                    code: codeCtrl.text.isNotEmpty ? codeCtrl.text : _deriveCode(nameCtrl.text),
                  );
                  Navigator.pop(ctx);
                }
              },
              child: const Text('Add Department', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<CampusHierarchyDesignerController>();
    final courses = controller.courses;
    final departments = controller.departments;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Step 2: Department Configuration',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          AppSpacing.verticalXs,
          Text(
            'Add the academic departments under each course. Departments function as peer units within their course.',
            style: TextStyle(color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight, fontSize: 13.5),
          ),
          AppSpacing.verticalLg,

          // Iterate through every course
          ...courses.map((course) {
            final courseDepts = departments.where((d) => d.courseId == course.id).toList();

            return Container(
              margin: const EdgeInsets.only(bottom: 20),
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: isDark ? AppColors.surfaceDark : Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: isDark ? Colors.white10 : Colors.grey.shade200),
                boxShadow: [
                  BoxShadow(color: Colors.black.withValues(alpha: 0.02), blurRadius: 10, offset: const Offset(0, 3)),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Course Header Row with Overflow-Proof Compact Button
                  Row(
                    children: [
                      const Icon(Icons.school_rounded, color: AppColors.primary, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Course: ${course.name} (${course.code})',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton.filledTonal(
                        icon: const Icon(Icons.add_rounded, size: 20),
                        tooltip: 'Add Department',
                        style: IconButton.styleFrom(
                          backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                          foregroundColor: AppColors.primary,
                        ),
                        onPressed: () {
                          // Find the default "Main Program" stage created for this independent course
                          final stage = controller.stages.where((s) => s.courseId == course.id).firstOrNull;
                          _showAddDepartmentDialog(context, controller, course.id, stage?.id ?? '');
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Divider(),
                  const SizedBox(height: 12),

                  // List of Departments for this Course
                  if (courseDepts.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(12.0),
                      child: Row(
                        children: [
                          const Icon(Icons.info_outline_rounded, size: 16, color: AppColors.textSecondaryLight),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'No departments added under ${course.name} yet.',
                              style: const TextStyle(fontSize: 12, color: AppColors.textSecondaryLight),
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    ...courseDepts.map((dept) {
                      final secCount = controller.sections.where((s) => s.departmentId == dept.id).length;
                      return Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: isDark ? Colors.white10 : Colors.grey.shade200),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.domain_rounded, color: AppColors.secondary, size: 18),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('${dept.name} (${dept.code})', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                                  Text('$secCount Sections Configured', style: const TextStyle(fontSize: 11, color: AppColors.textSecondaryLight)),
                                ],
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.close_rounded, size: 18, color: AppColors.error),
                              onPressed: () => controller.removeDepartment(dept.id),
                            ),
                          ],
                        ),
                      );
                    }),
                ],
              ),
            );
          }),

          AppSpacing.verticalLg,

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
                  label: 'Continue to Sections',
                  height: 48,
                  onPressed: departments.isNotEmpty ? onNext : null,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
