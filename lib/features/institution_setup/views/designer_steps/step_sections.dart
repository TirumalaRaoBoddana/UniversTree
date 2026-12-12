import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
  final Set<String> _sessionAddedYears = {};

  @override
  void initState() {
    super.initState();
    final currentYear = DateTime.now().year;
    _sessionAddedYears.add('$currentYear-${currentYear + 1}');
  }

  int _getYearsCount(String durationStr) {
    final clean = durationStr.replaceAll(RegExp(r'[^0-9]'), '');
    final parsed = int.tryParse(clean);
    return (parsed != null && parsed > 0) ? parsed : 1;
  }

  void _showAddAcademicYearDialog() {
    int startYear = DateTime.now().year;
    int endYear = startYear + 1;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setState) {
          final isDark = Theme.of(context).brightness == Brightness.dark;
          return Dialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            backgroundColor: isDark ? AppColors.surfaceDark : Colors.white,
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.calendar_month_rounded, color: AppColors.primary),
                      SizedBox(width: 8),
                      Text('Add Academic Year', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Text('Select the calendar start and end year (1 Year Duration).', style: TextStyle(fontSize: 12, color: AppColors.textSecondaryLight)),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<int>(
                          value: startYear,
                          decoration: InputDecoration(
                            labelText: 'Start Year',
                            isDense: true,
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          items: List.generate(20, (i) => DateTime.now().year - 10 + i).map((y) => DropdownMenuItem(value: y, child: Text('$y'))).toList(),
                          onChanged: (v) {
                            if (v != null) {
                              setState(() {
                                startYear = v;
                                if (endYear <= startYear) endYear = startYear + 1;
                              });
                            }
                          },
                        ),
                      ),
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 16),
                        child: Text('to', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.textSecondaryLight)),
                      ),
                      Expanded(
                        child: DropdownButtonFormField<int>(
                          value: endYear,
                          decoration: InputDecoration(
                            labelText: 'End Year',
                            isDense: true,
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          items: List.generate(20, (i) => startYear + 1 + i).map((y) => DropdownMenuItem(value: y, child: Text('$y'))).toList(),
                          onChanged: (v) {
                            if (v != null) setState(() => endYear = v);
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        onPressed: () {
                          this.setState(() {
                            _sessionAddedYears.add('$startYear-$endYear');
                          });
                          Navigator.pop(ctx);
                        },
                        child: const Text('Add Year', style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _showAddSectionDialog({
    required BuildContext context,
    required CampusHierarchyDesignerController controller,
    required String courseId,
    required String stageId,
    required String departmentId,
    required int stageStudyYear,
    required String stageName,
    required String academicYear,
  }) {
    showDialog(
      context: context,
      builder: (ctx) => _AddSectionDialog(
        controller: controller,
        courseId: courseId,
        stageId: stageId,
        departmentId: departmentId,
        stageStudyYear: stageStudyYear,
        stageName: stageName,
        academicYear: academicYear,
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
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(32.0),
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

    // Aggregate unique academic years across all sections + session added ones
    final Set<String> existingYears = sections.where((s) => s.courseId == activeCourse.id).map((s) => s.academicYear).toSet();
    final List<String> allAcademicYears = {...existingYears, ..._sessionAddedYears}.toList();
    allAcademicYears.sort((a, b) => b.compareTo(a)); // Descending order (newest first)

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
            'Create Academic Years for each program, and configure sections dynamically for each study year within them.',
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

                // Program Level: Academic Years Configuration
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Academic Years', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    AppButton(
                      label: 'Add Academic Year',
                      icon: Icons.add_rounded,
                      height: 38,
                      onPressed: _showAddAcademicYearDialog,
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                if (courseStages.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(12.0),
                    child: Text('No stages configured. Please go back to Step 2.'),
                  )
                else if (allAcademicYears.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(12.0),
                    child: Text('No academic years added yet. Tap "Add Academic Year" to begin.'),
                  )
                else
                  // Iterate over each globally added Academic Year (e.g. 2026-2027)
                  ...allAcademicYears.map((academicYear) {
                    return Container(
                      margin: const EdgeInsets.only(bottom: 24),
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
                        boxShadow: [
                          BoxShadow(color: Colors.black.withValues(alpha: 0.02), blurRadius: 4, offset: const Offset(0, 1)),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Academic Year Header
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                            decoration: BoxDecoration(
                              color: isDark ? AppColors.primary.withValues(alpha: 0.15) : AppColors.primary.withValues(alpha: 0.08),
                              borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                              border: Border(bottom: BorderSide(color: AppColors.primary.withValues(alpha: 0.2))),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.calendar_today_rounded, size: 18, color: AppColors.primary),
                                const SizedBox(width: 8),
                                Text(
                                  'Academic Year: $academicYear',
                                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: AppColors.primary),
                                ),
                              ],
                            ),
                          ),

                          // Stages inside Academic Year
                          Padding(
                            padding: const EdgeInsets.all(16.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: courseStages.map((stage) {
                                final stageDepts = departments.where((d) => d.stageId == stage.id).toList();
                                final yearsCount = _getYearsCount(stage.duration);

                                // --- DIRECT STAGE (NO DEPARTMENTS) ---
                                if (!stage.hasAcademicUnits || stageDepts.isEmpty) {
                                  return Container(
                                    margin: const EdgeInsets.only(bottom: 16),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            const Icon(Icons.schema_rounded, color: AppColors.warning, size: 18),
                                            const SizedBox(width: 8),
                                            Expanded(
                                              child: Text('Stage: ${stage.name} ($yearsCount Years)', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.warning)),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 12),

                                        // Study Years Loop (1 to yearsCount)
                                        ...List.generate(yearsCount, (yIndex) {
                                          final studyYear = yIndex + 1;
                                          final yearSections = sections.where((s) => s.courseId == activeCourse.id && s.stageId == stage.id && s.departmentId.isEmpty && s.stageStudyYear == studyYear && s.academicYear == academicYear).toList();

                                          return Container(
                                            margin: const EdgeInsets.only(bottom: 12, left: 12),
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
                                                        'Year $studyYear (${stage.name})',
                                                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: AppColors.primary),
                                                        overflow: TextOverflow.ellipsis,
                                                      ),
                                                    ),
                                                    const SizedBox(width: 8),
                                                    ElevatedButton.icon(
                                                      icon: const Icon(Icons.add_rounded, size: 14),
                                                      label: const Text('Add Sections', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold)),
                                                      style: ElevatedButton.styleFrom(
                                                        backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                                                        foregroundColor: AppColors.primary,
                                                        elevation: 0,
                                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 0),
                                                        minimumSize: const Size(0, 32),
                                                      ),
                                                      onPressed: () => _showAddSectionDialog(
                                                        context: context,
                                                        controller: controller,
                                                        courseId: activeCourse.id,
                                                        stageId: stage.id,
                                                        departmentId: '',
                                                        stageStudyYear: studyYear,
                                                        stageName: stage.name,
                                                        academicYear: academicYear,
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
                                                        label: Text('${sec.name} (${sec.code})', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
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

                                // --- WITH DEPARTMENTS ---
                                return Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Padding(
                                      padding: const EdgeInsets.only(bottom: 12.0),
                                      child: Row(
                                        children: [
                                          const Icon(Icons.schema_rounded, color: AppColors.warning, size: 18),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Text('Stage: ${stage.name} ($yearsCount Years)', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.warning)),
                                          ),
                                        ],
                                      ),
                                    ),
                                    ...stageDepts.map((dept) {
                                      return Container(
                                        margin: const EdgeInsets.only(bottom: 16, left: 12),
                                        padding: const EdgeInsets.all(16),
                                        decoration: BoxDecoration(
                                          color: isDark ? Colors.white.withValues(alpha: 0.02) : Colors.white,
                                          borderRadius: BorderRadius.circular(16),
                                          border: Border.all(color: AppColors.secondary.withValues(alpha: 0.3)),
                                          boxShadow: [
                                            BoxShadow(color: Colors.black.withValues(alpha: 0.02), blurRadius: 4, offset: const Offset(0, 1)),
                                          ],
                                        ),
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                const Icon(Icons.domain_rounded, color: AppColors.secondary, size: 18),
                                                const SizedBox(width: 8),
                                                Expanded(
                                                  child: Text('${dept.name} (${dept.code})', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 12),

                                            // Study Years Loop for Department (1 to yearsCount)
                                            ...List.generate(yearsCount, (yIndex) {
                                              final studyYear = yIndex + 1;
                                              final deptYearSections = sections.where((s) => s.courseId == activeCourse.id && s.departmentId == dept.id && s.stageStudyYear == studyYear && s.academicYear == academicYear).toList();

                                              return Container(
                                                margin: const EdgeInsets.only(bottom: 10),
                                                padding: const EdgeInsets.all(12),
                                                decoration: BoxDecoration(
                                                  color: isDark ? Colors.white.withValues(alpha: 0.05) : const Color(0xFFF8FAFC),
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
                                                            'Year $studyYear',
                                                            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: AppColors.secondary),
                                                            overflow: TextOverflow.ellipsis,
                                                          ),
                                                        ),
                                                        const SizedBox(width: 8),
                                                        ElevatedButton.icon(
                                                          icon: const Icon(Icons.add_rounded, size: 14),
                                                          label: const Text('Add Sections', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold)),
                                                          style: ElevatedButton.styleFrom(
                                                            backgroundColor: AppColors.secondary.withValues(alpha: 0.1),
                                                            foregroundColor: AppColors.secondary,
                                                            elevation: 0,
                                                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 0),
                                                            minimumSize: const Size(0, 32),
                                                          ),
                                                          onPressed: () => _showAddSectionDialog(
                                                            context: context,
                                                            controller: controller,
                                                            courseId: activeCourse.id,
                                                            stageId: stage.id,
                                                            departmentId: dept.id,
                                                            stageStudyYear: studyYear,
                                                            stageName: '${dept.name} - Year $studyYear',
                                                            academicYear: academicYear,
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
                                                            label: Text('${sec.name} (${sec.code})', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                                                            onDeleted: () => controller.removeSection(sec.id),
                                                            deleteIcon: const Icon(Icons.cancel_rounded, size: 15),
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
                              }).toList(),
                            ),
                          ),
                        ],
                      ),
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

class _AddSectionDialog extends StatefulWidget {
  final CampusHierarchyDesignerController controller;
  final String courseId;
  final String stageId;
  final String departmentId;
  final int stageStudyYear;
  final String stageName;
  final String academicYear;

  const _AddSectionDialog({
    required this.controller,
    required this.courseId,
    required this.stageId,
    required this.departmentId,
    required this.stageStudyYear,
    required this.stageName,
    required this.academicYear,
  });

  @override
  State<_AddSectionDialog> createState() => _AddSectionDialogState();
}

class _AddSectionDialogState extends State<_AddSectionDialog> {
  bool _isAutoGenerate = true;
  int _sectionCount = 3;
  String _namingStyle = 'Uppercase (A, B, C)';
  final _prefixCtrl = TextEditingController(text: 'Section');

  final _customNameCtrl = TextEditingController();
  final _customCodeCtrl = TextEditingController();

  @override
  void dispose() {
    _prefixCtrl.dispose();
    _customNameCtrl.dispose();
    _customCodeCtrl.dispose();
    super.dispose();
  }

  String _getSuffix(int index) {
    if (_namingStyle.contains('Uppercase')) {
      return String.fromCharCode(65 + (index % 26));
    } else if (_namingStyle.contains('Lowercase')) {
      return String.fromCharCode(97 + (index % 26));
    } else {
      return '${index + 1}';
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      backgroundColor: isDark ? AppColors.surfaceDark : Colors.white,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 500),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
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
                        const Text(
                          'Configure Sections',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                        Text(
                          'Year ${widget.stageStudyYear} • ${widget.academicYear} • ${widget.stageName}',
                          style: const TextStyle(fontSize: 11, color: AppColors.textSecondaryLight),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, size: 20),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const Divider(height: 1),
              const SizedBox(height: 16),

              Flexible(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Segmented Control
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: GestureDetector(
                                onTap: () => setState(() => _isAutoGenerate = true),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(vertical: 10),
                                  decoration: BoxDecoration(
                                    color: _isAutoGenerate ? (isDark ? AppColors.primary.withValues(alpha: 0.3) : Colors.white) : Colors.transparent,
                                    borderRadius: BorderRadius.circular(8),
                                    boxShadow: _isAutoGenerate ? [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 4, offset: const Offset(0, 2))] : [],
                                  ),
                                  child: Center(
                                    child: Text('Auto-Generate', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: _isAutoGenerate ? AppColors.primary : AppColors.textSecondaryLight)),
                                  ),
                                ),
                              ),
                            ),
                            Expanded(
                              child: GestureDetector(
                                onTap: () => setState(() => _isAutoGenerate = false),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(vertical: 10),
                                  decoration: BoxDecoration(
                                    color: !_isAutoGenerate ? (isDark ? AppColors.primary.withValues(alpha: 0.3) : Colors.white) : Colors.transparent,
                                    borderRadius: BorderRadius.circular(8),
                                    boxShadow: !_isAutoGenerate ? [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 4, offset: const Offset(0, 2))] : [],
                                  ),
                                  child: Center(
                                    child: Text('Custom Single', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: !_isAutoGenerate ? AppColors.primary : AppColors.textSecondaryLight)),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      AppSpacing.verticalLg,

                      if (_isAutoGenerate) ...[
                        Row(
                          children: [
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                value: _namingStyle,
                                decoration: InputDecoration(
                                  labelText: 'Section Naming Style',
                                  isDense: true,
                                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                                ),
                                items: const [
                                  DropdownMenuItem(value: 'Uppercase (A, B, C)', child: Text('Uppercase (A, B, C)')),
                                  DropdownMenuItem(value: 'Lowercase (a, b, c)', child: Text('Lowercase (a, b, c)')),
                                  DropdownMenuItem(value: 'Numeric (1, 2, 3)', child: Text('Numeric (1, 2, 3)')),
                                ],
                                onChanged: (v) {
                                  if (v != null) setState(() => _namingStyle = v);
                                },
                              ),
                            ),
                          ],
                        ),
                        AppSpacing.verticalMd,
                        AppTextField(
                          controller: _prefixCtrl,
                          label: 'Prefix (Optional)',
                          hint: 'e.g. Section',
                          onChanged: (_) => setState((){}),
                        ),
                        AppSpacing.verticalLg,
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('Number of Sections:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                            Row(
                              children: [
                                InkWell(
                                  onTap: () { if (_sectionCount > 1) setState(() => _sectionCount--); },
                                  borderRadius: BorderRadius.circular(8),
                                  child: Container(
                                    padding: const EdgeInsets.all(6),
                                    decoration: BoxDecoration(color: isDark ? Colors.white10 : Colors.grey.shade200, borderRadius: BorderRadius.circular(8)),
                                    child: const Icon(Icons.remove_rounded, size: 16, color: AppColors.primary),
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 16),
                                  child: Text('$_sectionCount', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                                ),
                                InkWell(
                                  onTap: () { if (_sectionCount < 26) setState(() => _sectionCount++); },
                                  borderRadius: BorderRadius.circular(8),
                                  child: Container(
                                    padding: const EdgeInsets.all(6),
                                    decoration: BoxDecoration(color: isDark ? Colors.white10 : Colors.grey.shade200, borderRadius: BorderRadius.circular(8)),
                                    child: const Icon(Icons.add_rounded, size: 16, color: AppColors.primary),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        AppSpacing.verticalLg,
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.05),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.primary.withValues(alpha: 0.15)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Preview:', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.primary)),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: List.generate(_sectionCount, (i) {
                                  final suffix = _getSuffix(i);
                                  final prefix = _prefixCtrl.text.trim();
                                  final name = prefix.isNotEmpty ? '$prefix $suffix' : suffix;
                                  return Chip(
                                    label: Text(name, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                                    backgroundColor: isDark ? Colors.black26 : Colors.white,
                                    side: BorderSide.none,
                                    padding: EdgeInsets.zero,
                                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                  );
                                }),
                              ),
                            ],
                          ),
                        ),
                      ] else ...[
                        AppTextField(controller: _customNameCtrl, label: 'Section Name', hint: 'e.g. Section Alpha'),
                        AppSpacing.verticalMd,
                        AppTextField(controller: _customCodeCtrl, label: 'Section Code', hint: 'e.g. SEC_ALPHA'),
                      ],
                    ],
                  ),
                ),
              ),

              AppSpacing.verticalLg,

              // Action Buttons
              Row(
                children: [
                  Expanded(
                    child: AppButton(
                      label: 'Cancel',
                      variant: AppButtonVariant.outline,
                      height: 46,
                      onPressed: () => Navigator.pop(context),
                    ),
                  ),
                  AppSpacing.horizontalMd,
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      onPressed: () {
                        if (_isAutoGenerate) {
                          for(int i = 0; i < _sectionCount; i++) {
                            final suffix = _getSuffix(i);
                            final prefix = _prefixCtrl.text.trim();
                            final name = prefix.isNotEmpty ? '$prefix $suffix' : suffix;
                            final code = (prefix.isNotEmpty ? '${prefix.replaceAll(' ', '').toUpperCase()}_$suffix' : 'SEC_$suffix').toUpperCase();

                            widget.controller.addSection(
                              courseId: widget.courseId,
                              stageId: widget.stageId,
                              departmentId: widget.departmentId,
                              name: name,
                              code: code,
                              academicYear: widget.academicYear,
                              stageStudyYear: widget.stageStudyYear,
                            );
                          }
                        } else {
                          if (_customNameCtrl.text.isNotEmpty) {
                            widget.controller.addSection(
                              courseId: widget.courseId,
                              stageId: widget.stageId,
                              departmentId: widget.departmentId,
                              name: _customNameCtrl.text.trim(),
                              code: _customCodeCtrl.text.isNotEmpty ? _customCodeCtrl.text.trim().toUpperCase() : _customNameCtrl.text.trim().replaceAll(' ', '').toUpperCase(),
                              academicYear: widget.academicYear,
                              stageStudyYear: widget.stageStudyYear,
                            );
                          }
                        }
                        Navigator.pop(context);
                      },
                      child: const Text('Add Sections', style: TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
