import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../models/department_model.dart';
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

  void _showDepartmentDialog(
    BuildContext context,
    CampusHierarchyDesignerController controller,
    String courseId,
    String stageId, {
    DepartmentModel? existingDept,
  }) {
    showDialog(
      context: context,
      builder: (ctx) => _DepartmentFormDialog(
        controller: controller,
        courseId: courseId,
        stageId: stageId,
        existingDept: existingDept,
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
            'Add academic departments, branches, or streams under each program stage.',
            style: TextStyle(color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight, fontSize: 13.5),
          ),
          AppSpacing.verticalLg,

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
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: course.type == 'Integrated' ? AppColors.warning.withValues(alpha: 0.1) : AppColors.success.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(100),
                        ),
                        child: Text(
                          course.type == 'Integrated' ? 'INTEGRATED' : 'INDEPENDENT',
                          style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: course.type == 'Integrated' ? AppColors.warning : AppColors.success),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Divider(),
                  const SizedBox(height: 12),

                  if (courseStages.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(12.0),
                      child: Row(
                        children: [
                          const Icon(Icons.info_outline_rounded, size: 16, color: AppColors.textSecondaryLight),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'No stages configured for ${course.name} yet. Go to Step 2 to add stages.',
                              style: const TextStyle(fontSize: 12, color: AppColors.textSecondaryLight),
                            ),
                          ),
                        ],
                      ),
                    )
                  else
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
                                  activeThumbColor: AppColors.secondary,
                                  onChanged: (val) {
                                    if (!val && stageDepts.isNotEmpty) {
                                      showDialog(
                                        context: context,
                                        builder: (ctx) => AlertDialog(
                                          title: const Text('Disable Sub-Departments?'),
                                          content: Text(
                                            'Turning off academic units for "${stage.name}" will remove ${stageDepts.length} department(s) and their sections/HODs.',
                                          ),
                                          actions: [
                                            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
                                            ElevatedButton(
                                              style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
                                              onPressed: () {
                                                controller.toggleStageAcademicUnits(stage.id, false);
                                                Navigator.pop(ctx);
                                              },
                                              child: const Text('Disable & Remove', style: TextStyle(color: Colors.white)),
                                            ),
                                          ],
                                        ),
                                      );
                                    } else {
                                      controller.toggleStageAcademicUnits(stage.id, val);
                                    }
                                  },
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
                                    tooltip: 'Add Department',
                                    style: IconButton.styleFrom(
                                      backgroundColor: AppColors.secondary.withValues(alpha: 0.1),
                                      foregroundColor: AppColors.secondary,
                                    ),
                                    onPressed: () => _showDepartmentDialog(context, controller, course.id, stage.id),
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
                                  'No departments added under ${stage.name} yet. Tap "+" above to add departments.',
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
                                            Text(
                                              '${dept.unitType} • $secCount ${secCount == 1 ? 'Section' : 'Sections'} Configured',
                                              style: const TextStyle(fontSize: 11, color: AppColors.textSecondaryLight),
                                            ),
                                          ],
                                        ),
                                      ),
                                      IconButton(
                                        icon: const Icon(Icons.edit_outlined, size: 16, color: AppColors.primary),
                                        tooltip: 'Edit Department',
                                        onPressed: () => _showDepartmentDialog(context, controller, course.id, stage.id, existingDept: dept),
                                      ),
                                      IconButton(
                                        icon: const Icon(Icons.close_rounded, size: 16, color: AppColors.error),
                                        tooltip: 'Remove Department',
                                        onPressed: () {
                                          if (secCount > 0) {
                                            showDialog(
                                              context: context,
                                              builder: (ctx) => AlertDialog(
                                                title: Text('Remove ${dept.name}?'),
                                                content: Text('Removing "${dept.name}" will also delete $secCount section(s) and its HOD details.'),
                                                actions: [
                                                  TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
                                                  ElevatedButton(
                                                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
                                                    onPressed: () {
                                                      controller.removeDepartment(dept.id);
                                                      Navigator.pop(ctx);
                                                    },
                                                    child: const Text('Remove', style: TextStyle(color: Colors.white)),
                                                  ),
                                                ],
                                              ),
                                            );
                                          } else {
                                            controller.removeDepartment(dept.id);
                                          }
                                        },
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

class _DepartmentFormDialog extends StatefulWidget {
  final CampusHierarchyDesignerController controller;
  final String courseId;
  final String stageId;
  final DepartmentModel? existingDept;

  const _DepartmentFormDialog({
    required this.controller,
    required this.courseId,
    required this.stageId,
    this.existingDept,
  });

  @override
  State<_DepartmentFormDialog> createState() => _DepartmentFormDialogState();
}

class _DepartmentFormDialogState extends State<_DepartmentFormDialog> {
  late TextEditingController _nameCtrl;
  late TextEditingController _codeCtrl;
  late String _unitTypeSelection;
  String? _validationError;

  bool get _isEditing => widget.existingDept != null;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.existingDept?.name ?? '');
    _codeCtrl = TextEditingController(text: widget.existingDept?.code ?? '');
    final existingType = widget.existingDept?.unitType ?? 'Department';
    const validTypes = ['Department', 'Branch', 'Stream', 'Other'];
    _unitTypeSelection = validTypes.contains(existingType) ? existingType : 'Department';
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _codeCtrl.dispose();
    super.dispose();
  }

  String _deriveCode(String name) {
    final clean = name.trim().replaceAll(RegExp(r'[^a-zA-Z0-9]'), '');
    if (clean.isEmpty) return 'DEP';
    if (clean.length <= 3) return clean.toUpperCase();
    return clean.substring(0, 3).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    const suggestions = [
      'Computer Science', 'Artificial Intelligence', 'Data Science', 'Electronics & Communication',
      'Electrical Engineering', 'Mechanical Engineering', 'Civil Engineering', 'Mathematics', 'Physics',
      'Chemistry', 'English', 'MPC Stream', 'BiPC Stream'
    ];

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
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _isEditing ? 'Edit Department' : 'Create Department',
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                            overflow: TextOverflow.ellipsis,
                          ),
                          const Text(
                            'Add an academic unit, branch, or stream',
                            style: TextStyle(fontSize: 11, color: AppColors.textSecondaryLight),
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

                if (!_isEditing) ...[
                  const Text('Quick Suggestions:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textSecondaryLight)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: suggestions.map((s) {
                      final isSelected = _nameCtrl.text == s;
                      return InkWell(
                        onTap: () {
                          setState(() {
                            _nameCtrl.text = s;
                            _codeCtrl.text = _deriveCode(s);
                            _validationError = null;
                          });
                        },
                        borderRadius: BorderRadius.circular(100),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 150),
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: isSelected ? AppColors.secondary : AppColors.secondary.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(100),
                            border: Border.all(color: isSelected ? AppColors.secondary : AppColors.secondary.withValues(alpha: 0.2)),
                          ),
                          child: Text(
                            s,
                            style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: isSelected ? Colors.white : AppColors.secondary),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  AppSpacing.verticalLg,
                ],

                AppTextField(
                  controller: _nameCtrl,
                  label: 'Department Name',
                  hint: 'e.g. Computer Science / MPC Stream',
                  onChanged: (_) => setState(() => _validationError = null),
                ),
                AppSpacing.verticalMd,
                AppTextField(
                  controller: _codeCtrl,
                  label: 'Department Code',
                  hint: 'e.g. CSE / MPC',
                  onChanged: (_) => setState(() => _validationError = null),
                ),
                AppSpacing.verticalMd,

                const Text('Unit Classification:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textSecondaryLight)),
                const SizedBox(height: 6),
                DropdownButtonFormField<String>(
                  initialValue: _unitTypeSelection,
                  decoration: const InputDecoration(isDense: true),
                  items: const [
                    DropdownMenuItem(value: 'Department', child: Text('Department')),
                    DropdownMenuItem(value: 'Branch', child: Text('Branch')),
                    DropdownMenuItem(value: 'Stream', child: Text('Stream')),
                    DropdownMenuItem(value: 'Other', child: Text('Other Unit')),
                  ],
                  onChanged: (val) {
                    if (val != null) setState(() => _unitTypeSelection = val);
                  },
                ),

                if (_validationError != null) ...[
                  const SizedBox(height: 12),
                  Text(_validationError!, style: const TextStyle(color: AppColors.error, fontSize: 12, fontWeight: FontWeight.bold)),
                ],

                AppSpacing.verticalXl,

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
                          backgroundColor: AppColors.secondary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          elevation: 0,
                        ),
                        onPressed: () {
                          final name = _nameCtrl.text.trim();
                          if (name.isEmpty) {
                            setState(() => _validationError = 'Please enter a department name.');
                            return;
                          }
                          final code = (_codeCtrl.text.trim().isNotEmpty ? _codeCtrl.text.trim() : _deriveCode(name)).toUpperCase();
                          if (widget.controller.hasDepartmentCode(widget.stageId, code, excludeDeptId: widget.existingDept?.id)) {
                            setState(() => _validationError = 'Code "$code" already exists in this stage.');
                            return;
                          }
                          if (_isEditing) {
                            widget.controller.updateDepartment(
                              widget.existingDept!.id,
                              name: name,
                              code: code,
                              unitType: _unitTypeSelection,
                            );
                          } else {
                            widget.controller.addDepartment(
                              courseId: widget.courseId,
                              stageId: widget.stageId,
                              name: name,
                              code: code,
                              unitType: _unitTypeSelection,
                            );
                          }
                          Navigator.pop(context);
                        },
                        child: Text(
                          _isEditing ? 'Save Changes' : 'Add Department',
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                        ),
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
  }
}
