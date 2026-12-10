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
    String unitTypeSelection = 'Department';

    final suggestions = [
      'Computer Science', 'Artificial Intelligence', 'Data Science', 'Electronics & Communication',
      'Electrical Engineering', 'Mechanical Engineering', 'Civil Engineering', 'Mathematics', 'Physics',
      'Chemistry', 'English', 'MPC Stream', 'BiPC Stream'
    ];

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setState) {
          final isDark = Theme.of(context).brightness == Brightness.dark;

          return Dialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
            backgroundColor: isDark ? AppColors.surfaceDark : Colors.white,
            insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header Row
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: AppColors.secondary.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: const Icon(Icons.domain_rounded, color: AppColors.secondary, size: 22),
                          ),
                          const SizedBox(width: 12),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Add Academic Unit',
                                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                                  overflow: TextOverflow.ellipsis,
                                ),
                                Text(
                                  'Department, Branch, or Stream',
                                  style: TextStyle(fontSize: 11, color: AppColors.textSecondaryLight),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close_rounded, size: 20),
                            onPressed: () => Navigator.pop(ctx),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      const Divider(height: 1),
                      const SizedBox(height: 20),

                      const Text('Quick Suggestions:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textSecondaryLight)),
                      const SizedBox(height: 8),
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
                      AppTextField(controller: nameCtrl, label: 'Unit Name', hint: 'e.g. Computer Science / MPC Stream'),
                      AppSpacing.verticalMd,
                      AppTextField(controller: codeCtrl, label: 'Unit Code', hint: 'e.g. CSE / MPC'),
                      AppSpacing.verticalMd,

                      const Text('Unit Classification:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textSecondaryLight)),
                      const SizedBox(height: 6),
                      DropdownButtonFormField<String>(
                        initialValue: unitTypeSelection,
                        decoration: const InputDecoration(isDense: true),
                        items: const [
                          DropdownMenuItem(value: 'Department', child: Text('Department')),
                          DropdownMenuItem(value: 'Branch', child: Text('Branch')),
                          DropdownMenuItem(value: 'Stream', child: Text('Stream')),
                          DropdownMenuItem(value: 'Other', child: Text('Other Unit')),
                        ],
                        onChanged: (val) {
                          if (val != null) setState(() => unitTypeSelection = val);
                        },
                      ),

                      AppSpacing.verticalXl,

                      // Actions
                      Row(
                        children: [
                          Expanded(
                            child: AppButton(
                              label: 'Cancel',
                              variant: AppButtonVariant.outline,
                              height: 46,
                              onPressed: () => Navigator.pop(ctx),
                            ),
                          ),
                          AppSpacing.horizontalMd,
                          Expanded(
                            child: AppButton(
                              label: 'Add Unit',
                              icon: Icons.check_rounded,
                              height: 46,
                              onPressed: () {
                                if (nameCtrl.text.isNotEmpty) {
                                  controller.addDepartment(
                                    courseId: courseId,
                                    stageId: stageId,
                                    name: nameCtrl.text,
                                    code: codeCtrl.text.isNotEmpty ? codeCtrl.text : _deriveCode(nameCtrl.text),
                                    description: unitTypeSelection,
                                  );
                                  Navigator.pop(ctx);
                                }
                              },
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<CampusHierarchyDesignerController>();
    final courses = controller.courses;
    final stages = controller.stages;
    final departments = controller.departments;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Step 3: Department Configuration',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          AppSpacing.verticalXs,
          Text(
            'Optionally add academic units (Departments, Branches, or Streams) under each stage. Stages can also have zero units if students enroll directly into sections.',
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
                  // Course Header Row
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
                                child: Text(
                                  'Stage: ${stage.name}',
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                                ),
                              ),
                              Switch(
                                value: stage.hasAcademicUnits,
                                activeColor: AppColors.secondary,
                                onChanged: (val) => controller.toggleStageAcademicUnits(stage.id, val),
                              ),
                              const SizedBox(width: 4),
                              Text(
                                stage.hasAcademicUnits ? 'Has Units' : 'No Units',
                                style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: stage.hasAcademicUnits ? AppColors.secondary : AppColors.textSecondaryLight),
                              ),
                              if (stage.hasAcademicUnits) ...[
                                const SizedBox(width: 8),
                                IconButton.filledTonal(
                                  icon: const Icon(Icons.add_rounded, size: 18),
                                  tooltip: 'Add Academic Unit',
                                  style: IconButton.styleFrom(
                                    backgroundColor: AppColors.secondary.withValues(alpha: 0.1),
                                    foregroundColor: AppColors.secondary,
                                  ),
                                  onPressed: () => _showAddDepartmentDialog(context, controller, course.id, stage.id),
                                ),
                              ],
                            ],
                          ),

                          const SizedBox(height: 8),

                          if (!stage.hasAcademicUnits)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 6.0),
                              child: Row(
                                children: [
                                  const Icon(Icons.info_outline_rounded, size: 16, color: AppColors.textSecondaryLight),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      'Students in "${stage.name}" skip sub-departments and enroll directly into Stage Sections in Step 4.',
                                      style: const TextStyle(fontSize: 12, color: AppColors.textSecondaryLight, fontStyle: FontStyle.italic),
                                    ),
                                  ),
                                ],
                              ),
                            )
                          else if (stageDepts.isEmpty)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 6.0),
                              child: Text(
                                'No units added under ${stage.name} yet. Tap "+" above to add departments, streams, or branches.',
                                style: const TextStyle(fontSize: 12, color: AppColors.textSecondaryLight),
                              ),
                            )
                          else
                            ...stageDepts.map((dept) {
                              final secCount = controller.sections.where((s) => s.departmentId == dept.id).length;
                              return Container(
                                margin: const EdgeInsets.only(top: 6),
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.white,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: isDark ? Colors.white10 : Colors.grey.shade200),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(Icons.domain_rounded, color: AppColors.secondary, size: 16),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text('${dept.name} (${dept.code})', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                                          Text('$secCount Sections Configured', style: const TextStyle(fontSize: 11, color: AppColors.textSecondaryLight)),
                                        ],
                                      ),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.close_rounded, size: 16, color: AppColors.error),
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
