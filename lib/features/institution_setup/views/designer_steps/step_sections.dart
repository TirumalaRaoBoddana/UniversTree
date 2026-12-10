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

  int _getYearsCount(String durationStr) {
    final clean = durationStr.replaceAll(RegExp(r'[^0-9]'), '');
    final parsed = int.tryParse(clean);
    return (parsed != null && parsed > 0) ? parsed : 1;
  }

  void _showAddSectionDialog({
    required BuildContext context,
    required CampusHierarchyDesignerController controller,
    required String courseId,
    required String stageId,
    required String departmentId,
    required int stageStudyYear,
    required String stageName,
  }) {
    final nameCtrl = TextEditingController();
    final codeCtrl = TextEditingController();
    final yearCtrl = TextEditingController(text: '2026-2027');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            const Icon(Icons.class_rounded, color: AppColors.primary),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Add Section (Year $stageStudyYear)',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Adding section under $stageName • Year $stageStudyYear',
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.primary),
              ),
              AppSpacing.verticalMd,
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
                  stageStudyYear: stageStudyYear,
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
            'Configure class sections independently for each academic study year within your stages and departments.',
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
                    final yearsCount = _getYearsCount(stage.duration);

                    // If stage has no departments, show direct stage-level study years & sections!
                    if (!stage.hasAcademicUnits || stageDepts.isEmpty) {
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
                                      Text('Duration: ${stage.duration.isEmpty ? '1 Year' : stage.duration} ($yearsCount Study Years)', style: const TextStyle(fontSize: 11, color: AppColors.textSecondaryLight)),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),

                            // Study Years Loop (1 to yearsCount)
                            ...List.generate(yearsCount, (yIndex) {
                              final studyYear = yIndex + 1;
                              final yearSections = sections.where((s) => s.stageId == stage.id && s.departmentId.isEmpty && s.stageStudyYear == studyYear).toList();

                              return Container(
                                margin: const EdgeInsets.only(bottom: 8),
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.white,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: isDark ? Colors.white10 : Colors.grey.shade200),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Expanded(
                                          child: Text(
                                            'Study Year $studyYear (${stage.name})',
                                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5, color: AppColors.primary),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        IconButton.filledTonal(
                                          icon: const Icon(Icons.add_rounded, size: 16),
                                          tooltip: 'Add Section for Year $studyYear',
                                          style: IconButton.styleFrom(
                                            backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                                            foregroundColor: AppColors.primary,
                                            padding: const EdgeInsets.all(4),
                                          ),
                                          onPressed: () => _showAddSectionDialog(
                                            context: context,
                                            controller: controller,
                                            courseId: course.id,
                                            stageId: stage.id,
                                            departmentId: '',
                                            stageStudyYear: studyYear,
                                            stageName: stage.name,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 6),

                                    if (yearSections.isEmpty)
                                      const Text('No sections configured for this year yet.', style: TextStyle(fontSize: 11.5, color: AppColors.textSecondaryLight, fontStyle: FontStyle.italic))
                                    else
                                      Wrap(
                                        spacing: 6,
                                        runSpacing: 6,
                                        children: yearSections.map((sec) {
                                          return Chip(
                                            avatar: const Icon(Icons.class_rounded, size: 13, color: AppColors.primary),
                                            label: Text('${sec.name} (${sec.academicYear})', style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold)),
                                            onDeleted: () => controller.removeSection(sec.id),
                                            deleteIcon: const Icon(Icons.cancel_rounded, size: 15),
                                            backgroundColor: AppColors.primary.withValues(alpha: 0.08),
                                            side: BorderSide(color: AppColors.primary.withValues(alpha: 0.2)),
                                          );
                                        }).toList(),
                                      ),
                                  ],
                                ),
                              );
                            }),
                          ],
                        ),
                      );
                    }

                    // Otherwise, render sections under each department grouped by Study Year
                    return Column(
                      children: stageDepts.map((dept) {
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
                                        Text('Stage: ${stage.name} • $yearsCount Academic Years', style: const TextStyle(fontSize: 11, color: AppColors.textSecondaryLight)),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),

                              // Study Years Loop for Department (1 to yearsCount)
                              ...List.generate(yearsCount, (yIndex) {
                                final studyYear = yIndex + 1;
                                final deptYearSections = sections.where((s) => s.departmentId == dept.id && s.stageStudyYear == studyYear).toList();

                                return Container(
                                  margin: const EdgeInsets.only(bottom: 8),
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.white,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(color: isDark ? Colors.white10 : Colors.grey.shade200),
                                  ),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          Expanded(
                                            child: Text(
                                              'Academic Year $studyYear (Year $studyYear)',
                                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5, color: AppColors.secondary),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          IconButton.filledTonal(
                                            icon: const Icon(Icons.add_rounded, size: 16),
                                            tooltip: 'Add Section for Year $studyYear',
                                            style: IconButton.styleFrom(
                                              backgroundColor: AppColors.secondary.withValues(alpha: 0.1),
                                              foregroundColor: AppColors.secondary,
                                              padding: const EdgeInsets.all(4),
                                            ),
                                            onPressed: () => _showAddSectionDialog(
                                              context: context,
                                              controller: controller,
                                              courseId: course.id,
                                              stageId: stage.id,
                                              departmentId: dept.id,
                                              stageStudyYear: studyYear,
                                              stageName: '${dept.name} - Year $studyYear',
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 6),

                                      if (deptYearSections.isEmpty)
                                        const Text('No sections configured for this year yet.', style: TextStyle(fontSize: 11.5, color: AppColors.textSecondaryLight, fontStyle: FontStyle.italic))
                                      else
                                        Wrap(
                                          spacing: 6,
                                          runSpacing: 6,
                                          children: deptYearSections.map((sec) {
                                            return Chip(
                                              avatar: const Icon(Icons.class_rounded, size: 13, color: AppColors.primary),
                                              label: Text('${sec.name} (${sec.academicYear})', style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold)),
                                              onDeleted: () => controller.removeSection(sec.id),
                                              deleteIcon: const Icon(Icons.cancel_rounded, size: 15),
                                              backgroundColor: AppColors.primary.withValues(alpha: 0.08),
                                              side: BorderSide(color: AppColors.primary.withValues(alpha: 0.2)),
                                            );
                                          }).toList(),
                                        ),
                                    ],
                                  ),
                                );
                              }),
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
