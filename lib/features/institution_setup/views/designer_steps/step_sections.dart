import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../models/course_model.dart';
import '../../../../widgets/app_button.dart';
import '../../../../widgets/app_text_field.dart';
import '../../controllers/campus_hierarchy_designer_controller.dart';

class StepSections extends StatefulWidget {
  final VoidCallback onNext;
  final VoidCallback onBack;

  const StepSections({
    super.key,
    required this.onNext,
    required this.onBack,
  });

  @override
  State<StepSections> createState() => _StepSectionsState();
}

class _StepSectionsState extends State<StepSections> {
  int _activeCourseIndex = 0;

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
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.class_rounded, color: AppColors.primary, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Add Section',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  Text(
                    'Year $stageStudyYear • $stageName',
                    style: const TextStyle(fontSize: 11, color: AppColors.textSecondaryLight),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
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
              foregroundColor: Colors.white,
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
            child: const Text('Add Section', style: TextStyle(fontWeight: FontWeight.bold)),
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

    if (courses.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32.0),
          child: Text('No courses available to configure sections.', style: TextStyle(color: AppColors.textSecondaryLight)),
        ),
      );
    }

    // Safely clamp active index
    if (_activeCourseIndex >= courses.length) {
      _activeCourseIndex = courses.length - 1;
    }
    if (_activeCourseIndex < 0) _activeCourseIndex = 0;

    final CourseModel activeCourse = courses[_activeCourseIndex];
    final courseStages = stages.where((s) => s.courseId == activeCourse.id).toList();
    courseStages.sort((a, b) => a.sequence.compareTo(b.sequence));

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
            'Configure class sections dynamically for each study year. Process one program at a time.',
            style: TextStyle(color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight, fontSize: 13.5),
          ),
          AppSpacing.verticalLg,

          // Horizontal Course Tabs Navigator
          SizedBox(
            height: 48,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: courses.length,
              itemBuilder: (context, index) {
                final course = courses[index];
                final isActive = index == _activeCourseIndex;

                // Check if sections are completely configured for this course (basic proxy check)
                final hasSections = sections.any((s) => s.courseId == course.id);

                return Padding(
                  padding: const EdgeInsets.only(right: 12.0),
                  child: InkWell(
                    onTap: () {
                      setState(() {
                        _activeCourseIndex = index;
                      });
                    },
                    borderRadius: BorderRadius.circular(100),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(
                        color: isActive ? AppColors.primary : (hasSections ? AppColors.success.withValues(alpha: 0.1) : Colors.transparent),
                        borderRadius: BorderRadius.circular(100),
                        border: Border.all(
                          color: isActive ? AppColors.primary : (hasSections ? AppColors.success : Colors.grey.shade300),
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Row(
                        children: [
                          Icon(
                            hasSections && !isActive ? Icons.check_circle_rounded : Icons.school_rounded,
                            size: 16,
                            color: isActive ? Colors.white : (hasSections ? AppColors.success : Colors.grey.shade600),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            course.code,
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                              color: isActive ? Colors.white : (hasSections ? AppColors.success : Colors.grey.shade700),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          
          AppSpacing.verticalLg,

          // Active Course Configuration Card
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: isDark ? AppColors.surfaceDark : Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.primary.withValues(alpha: 0.2), width: 1.5),
              boxShadow: [
                BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 16, offset: const Offset(0, 4)),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.school_rounded, color: AppColors.primary, size: 24),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Active Program', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.textSecondaryLight)),
                          Text(
                            '${activeCourse.name} (${activeCourse.code})',
                            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                const Divider(),
                const SizedBox(height: 16),

                if (courseStages.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(12.0),
                    child: Text('No stages configured. Please go back to Step 2.'),
                  )
                else
                  // Iterate Stages under this Active Course
                  ...courseStages.map((stage) {
                    final stageDepts = departments.where((d) => d.stageId == stage.id).toList();
                    final yearsCount = _getYearsCount(stage.duration);

                    // If stage has no departments, show direct stage-level study years & sections!
                    if (!stage.hasAcademicUnits || stageDepts.isEmpty) {
                      return Container(
                        margin: const EdgeInsets.only(bottom: 16),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.warning.withValues(alpha: 0.3)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(Icons.schema_rounded, color: AppColors.warning, size: 20),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text('Stage: ${stage.name}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                                      Text('Duration: ${stage.duration.isEmpty ? '1 Year' : stage.duration} ($yearsCount Study Years)', style: const TextStyle(fontSize: 11, color: AppColors.textSecondaryLight)),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),

                            // Study Years Loop (1 to yearsCount)
                            ...List.generate(yearsCount, (yIndex) {
                              final studyYear = yIndex + 1;
                              final yearSections = sections.where((s) => s.stageId == stage.id && s.departmentId.isEmpty && s.stageStudyYear == studyYear).toList();

                              return Container(
                                margin: const EdgeInsets.only(bottom: 12),
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.white,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(color: isDark ? Colors.white10 : Colors.grey.shade200),
                                  boxShadow: [
                                    BoxShadow(color: Colors.black.withValues(alpha: 0.02), blurRadius: 4, offset: const Offset(0, 1)),
                                  ],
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
                                            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: AppColors.primary),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        ElevatedButton.icon(
                                          icon: const Icon(Icons.add_rounded, size: 16),
                                          label: const Text('Add Section', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                                            foregroundColor: AppColors.primary,
                                            elevation: 0,
                                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 0),
                                          ),
                                          onPressed: () => _showAddSectionDialog(
                                            context: context,
                                            controller: controller,
                                            courseId: activeCourse.id,
                                            stageId: stage.id,
                                            departmentId: '',
                                            stageStudyYear: studyYear,
                                            stageName: stage.name,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 10),

                                    if (yearSections.isEmpty)
                                      const Text('No sections configured for this year yet.', style: TextStyle(fontSize: 11.5, color: AppColors.textSecondaryLight, fontStyle: FontStyle.italic))
                                    else
                                      Wrap(
                                        spacing: 8,
                                        runSpacing: 8,
                                        children: yearSections.map((sec) {
                                          return Chip(
                                            avatar: const Icon(Icons.class_rounded, size: 14, color: AppColors.primary),
                                            label: Text('${sec.name} (${sec.academicYear})', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                                            onDeleted: () => controller.removeSection(sec.id),
                                            deleteIcon: const Icon(Icons.cancel_rounded, size: 16),
                                            backgroundColor: AppColors.primary.withValues(alpha: 0.08),
                                            side: BorderSide(color: AppColors.primary.withValues(alpha: 0.2)),
                                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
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
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8.0, left: 4),
                          child: Text(
                            'Stage: ${stage.name} (${yearsCount} Years)',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.warning),
                          ),
                        ),
                        ...stageDepts.map((dept) {
                          return Container(
                            margin: const EdgeInsets.only(bottom: 16),
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: AppColors.secondary.withValues(alpha: 0.2)),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const Icon(Icons.domain_rounded, color: AppColors.secondary, size: 20),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text('${dept.name} (${dept.code})', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                                          Text('Department Configuration', style: const TextStyle(fontSize: 11, color: AppColors.textSecondaryLight)),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 16),

                                // Study Years Loop for Department (1 to yearsCount)
                                ...List.generate(yearsCount, (yIndex) {
                                  final studyYear = yIndex + 1;
                                  final deptYearSections = sections.where((s) => s.departmentId == dept.id && s.stageStudyYear == studyYear).toList();

                                  return Container(
                                    margin: const EdgeInsets.only(bottom: 12),
                                    padding: const EdgeInsets.all(14),
                                    decoration: BoxDecoration(
                                      color: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.white,
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(color: isDark ? Colors.white10 : Colors.grey.shade200),
                                      boxShadow: [
                                        BoxShadow(color: Colors.black.withValues(alpha: 0.02), blurRadius: 4, offset: const Offset(0, 1)),
                                      ],
                                    ),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                          children: [
                                            Expanded(
                                              child: Text(
                                                'Academic Year $studyYear',
                                                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: AppColors.secondary),
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            ElevatedButton.icon(
                                              icon: const Icon(Icons.add_rounded, size: 16),
                                              label: const Text('Add Section', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                                              style: ElevatedButton.styleFrom(
                                                backgroundColor: AppColors.secondary.withValues(alpha: 0.1),
                                                foregroundColor: AppColors.secondary,
                                                elevation: 0,
                                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 0),
                                              ),
                                              onPressed: () => _showAddSectionDialog(
                                                context: context,
                                                controller: controller,
                                                courseId: activeCourse.id,
                                                stageId: stage.id,
                                                departmentId: dept.id,
                                                stageStudyYear: studyYear,
                                                stageName: '${dept.name} - Year $studyYear',
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 10),

                                        if (deptYearSections.isEmpty)
                                          const Text('No sections configured for this year yet.', style: TextStyle(fontSize: 11.5, color: AppColors.textSecondaryLight, fontStyle: FontStyle.italic))
                                        else
                                          Wrap(
                                            spacing: 8,
                                            runSpacing: 8,
                                            children: deptYearSections.map((sec) {
                                              return Chip(
                                                avatar: const Icon(Icons.class_rounded, size: 13, color: AppColors.secondary),
                                                label: Text('${sec.name} (${sec.academicYear})', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                                                onDeleted: () => controller.removeSection(sec.id),
                                                deleteIcon: const Icon(Icons.cancel_rounded, size: 16),
                                                backgroundColor: AppColors.secondary.withValues(alpha: 0.08),
                                                side: BorderSide(color: AppColors.secondary.withValues(alpha: 0.2)),
                                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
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
                      ],
                    );
                  }),
              ],
            ),
          ),

          AppSpacing.verticalXl,

          Row(
            children: [
              Expanded(
                child: AppButton(
                  label: 'Back',
                  variant: AppButtonVariant.outline,
                  height: 48,
                  onPressed: widget.onBack,
                ),
              ),
              AppSpacing.horizontalMd,
              Expanded(
                child: AppButton(
                  label: _activeCourseIndex < courses.length - 1 ? 'Next Program' : 'Continue to HOD Details',
                  height: 48,
                  onPressed: () {
                    if (_activeCourseIndex < courses.length - 1) {
                      setState(() => _activeCourseIndex++);
                    } else {
                      widget.onNext();
                    }
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
