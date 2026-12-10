import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../widgets/app_button.dart';
import '../../../../widgets/app_text_field.dart';
import '../../controllers/campus_hierarchy_designer_controller.dart';

class StepSections extends StatelessWidget {
  final VoidCallback onNext;
  final VoidCallback onBack;

  const StepSections({
    super.key,
    required this.onNext,
    required this.onBack,
  });

  void _showAddSectionDialog(BuildContext context, CampusHierarchyDesignerController controller, String courseId, String stageId, String departmentId) {
    final nameCtrl = TextEditingController();
    final codeCtrl = TextEditingController();
    final yearCtrl = TextEditingController(text: '2026-2027');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.class_rounded, color: AppColors.primary),
            SizedBox(width: 8),
            Flexible(child: Text('Create Section', overflow: TextOverflow.ellipsis)),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppTextField(controller: nameCtrl, label: 'Section Name', hint: 'e.g. Section A'),
              AppSpacing.verticalMd,
              AppTextField(controller: codeCtrl, label: 'Section Code', hint: 'e.g. SEC_A'),
              AppSpacing.verticalMd,
              AppTextField(controller: yearCtrl, label: 'Academic Year', hint: 'e.g. 2026-2027'),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () {
              if (nameCtrl.text.isNotEmpty) {
                controller.addSection(
                  courseId: courseId,
                  stageId: stageId,
                  departmentId: departmentId,
                  name: nameCtrl.text,
                  code: codeCtrl.text.isNotEmpty ? codeCtrl.text : nameCtrl.text.replaceAll(' ', '').toUpperCase(),
                  academicYear: yearCtrl.text,
                );
                Navigator.pop(ctx);
              }
            },
            child: const Text('Add Section', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<CampusHierarchyDesignerController>();
    final courses = controller.courses;
    final stages = controller.stages;
    final departments = controller.departments;
    final sections = controller.sections;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Step 4: Section Configuration',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          AppSpacing.verticalXs,
          Text(
            'Add student sections under each department or directly under stages without sub-departments.',
            style: TextStyle(color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight, fontSize: 13.5),
          ),
          AppSpacing.verticalLg,

          // Iterate through every course
          ...courses.map((course) {
            final courseStages = stages.where((s) => s.courseId == course.id).toList();
            courseStages.sort((a, b) => a.sequence.compareTo(b.sequence));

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
                  Row(
                    children: [
                      const Icon(Icons.school_rounded, color: AppColors.primary, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Program: ${course.name} (${course.code})',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Divider(),
                  const SizedBox(height: 12),

                  // Iterate Stages under this Course
                  ...courseStages.map((stage) {
                    final stageDepts = departments.where((d) => d.stageId == stage.id).toList();

                    // If stage has no departments, show direct stage-level sections!
                    if (!stage.hasAcademicUnits || stageDepts.isEmpty) {
                      final stageSections = sections.where((s) => s.stageId == stage.id && s.departmentId.isEmpty).toList();

                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: isDark ? Colors.white10 : Colors.grey.shade200),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(Icons.schema_rounded, color: AppColors.warning, size: 18),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text('Stage: ${stage.name}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                                      const Text('Direct Stage Sections (No Departments)', style: TextStyle(fontSize: 11, color: AppColors.textSecondaryLight)),
                                    ],
                                  ),
                                ),
                                IconButton.filledTonal(
                                  icon: const Icon(Icons.add_rounded, size: 18),
                                  tooltip: 'Add Stage Section',
                                  style: IconButton.styleFrom(
                                    backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                                    foregroundColor: AppColors.primary,
                                  ),
                                  onPressed: () => _showAddSectionDialog(context, controller, course.id, stage.id, ''),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),

                            if (stageSections.isEmpty)
                              const Padding(
                                padding: EdgeInsets.all(6.0),
                                child: Text('No sections created directly under this stage yet.', style: TextStyle(fontSize: 12, color: AppColors.textSecondaryLight)),
                              )
                            else
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: stageSections.map((sec) {
                                  return Chip(
                                    avatar: const Icon(Icons.class_rounded, size: 14, color: AppColors.primary),
                                    label: Text('${sec.name} (${sec.academicYear})', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                                    onDeleted: () => controller.removeSection(sec.id),
                                    deleteIcon: const Icon(Icons.cancel_rounded, size: 16),
                                    backgroundColor: AppColors.primary.withValues(alpha: 0.08),
                                    side: BorderSide(color: AppColors.primary.withValues(alpha: 0.2)),
                                  );
                                }).toList(),
                              ),
                          ],
                        ),
                      );
                    }

                    // Otherwise, render department sections under each department
                    return Column(
                      children: stageDepts.map((dept) {
                        final deptSections = sections.where((s) => s.departmentId == dept.id).toList();

                        return Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: isDark ? Colors.white10 : Colors.grey.shade200),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(Icons.domain_rounded, color: AppColors.secondary, size: 18),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text('${dept.name} (${dept.code})', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                                        Text('Stage: ${stage.name}', style: const TextStyle(fontSize: 11, color: AppColors.textSecondaryLight)),
                                      ],
                                    ),
                                  ),
                                  IconButton.filledTonal(
                                    icon: const Icon(Icons.add_rounded, size: 18),
                                    tooltip: 'Add Department Section',
                                    style: IconButton.styleFrom(
                                      backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                                      foregroundColor: AppColors.primary,
                                    ),
                                    onPressed: () => _showAddSectionDialog(context, controller, course.id, stage.id, dept.id),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),

                              if (deptSections.isEmpty)
                                const Padding(
                                  padding: EdgeInsets.all(6.0),
                                  child: Text('No sections created under this department yet.', style: TextStyle(fontSize: 12, color: AppColors.textSecondaryLight)),
                                )
                              else
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: deptSections.map((sec) {
                                    return Chip(
                                      avatar: const Icon(Icons.class_rounded, size: 14, color: AppColors.primary),
                                      label: Text('${sec.name} (${sec.academicYear})', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                                      onDeleted: () => controller.removeSection(sec.id),
                                      deleteIcon: const Icon(Icons.cancel_rounded, size: 16),
                                      backgroundColor: AppColors.primary.withValues(alpha: 0.08),
                                      side: BorderSide(color: AppColors.primary.withValues(alpha: 0.2)),
                                    );
                                  }).toList(),
                                ),
                            ],
                          ),
                        );
                      }).toList(),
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
                  label: 'Continue to HOD Details',
                  height: 48,
                  onPressed: onNext,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
