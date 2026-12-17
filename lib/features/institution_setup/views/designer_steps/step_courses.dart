import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../models/course_model.dart';
import '../../../../widgets/app_button.dart';
import '../../../../widgets/app_card.dart';
import '../../../../widgets/app_text_field.dart';
import '../../controllers/campus_hierarchy_designer_controller.dart';

class StepCourses extends StatelessWidget {
  final VoidCallback onNext;

  const StepCourses({
    super.key,
    required this.onNext,
  });

  void _showCourseDialog(
    BuildContext context,
    CampusHierarchyDesignerController controller, {
    CourseModel? existingCourse,
  }) {
    showDialog(
      context: context,
      builder: (ctx) => _CourseFormDialog(
        controller: controller,
        existingCourse: existingCourse,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<CampusHierarchyDesignerController>();
    final courses = controller.courses;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Step 1: Academic Courses',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          AppSpacing.verticalXs,
          Text(
            'Academic Courses represent top-level degree streams or program classifications in your university.',
            style: TextStyle(color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight, fontSize: 13.5),
          ),
          AppSpacing.verticalLg,

          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.info_outline_rounded, color: AppColors.primary, size: 20),
                    SizedBox(width: 8),
                    Text('What is an Academic Course?', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.primary)),
                  ],
                ),
                SizedBox(height: 8),
                Text(
                  'An Academic Course groups related stages and departments together. For example, "Engineering" houses Computer Science and ECE departments, whereas "Arts & Science" houses Mathematics and Physics.',
                  style: TextStyle(fontSize: 12.5, height: 1.4),
                ),
              ],
            ),
          ),

          AppSpacing.verticalLg,

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Added Courses (${courses.length})',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              AppButton(
                label: 'Add Course',
                icon: Icons.add_circle_rounded,
                height: 42,
                onPressed: () => _showCourseDialog(context, controller),
              ),
            ],
          ),

          AppSpacing.verticalMd,

          if (courses.isEmpty)
            AppCard(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Center(
                  child: Column(
                    children: [
                      const Icon(Icons.school_outlined, size: 48, color: AppColors.borderLight),
                      AppSpacing.verticalMd,
                      const Text('No courses added yet.', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                      AppSpacing.verticalXs,
                      const Text('Tap "Add Course" above to start building your hierarchy.'),
                    ],
                  ),
                ),
              ),
            )
          else
            ...courses.map((course) {
              final isSelected = controller.selectedNodeId == course.id;
              final stageCount = controller.stages.where((s) => s.courseId == course.id).length;
              final deptCount = controller.departments.where((d) => d.courseId == course.id).length;

              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: isSelected ? AppColors.primary.withValues(alpha: 0.1) : (isDark ? AppColors.surfaceDark : Colors.white),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: isSelected ? AppColors.primary : (isDark ? Colors.white10 : Colors.grey.shade200), width: isSelected ? 2 : 1),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(12)),
                      child: const Icon(Icons.school_rounded, color: AppColors.primary, size: 22),
                    ),
                    AppSpacing.horizontalMd,
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('${course.name} (${course.code})', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                          Text(
                            '${course.type} • $stageCount ${stageCount == 1 ? 'Stage' : 'Stages'} • $deptCount ${deptCount == 1 ? 'Dept' : 'Depts'}',
                            style: TextStyle(fontSize: 12, color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.edit_outlined, size: 20, color: AppColors.primary),
                      tooltip: 'Edit Course',
                      onPressed: () => _showCourseDialog(context, controller, existingCourse: course),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline_rounded, color: AppColors.error),
                      tooltip: 'Remove Course',
                      onPressed: () {
                        showDialog(
                          context: context,
                          builder: (ctx) => AlertDialog(
                            title: Text('Remove ${course.name}?'),
                            content: const Text('Removing this course will also delete all its associated stages, departments, sections, and HOD details.'),
                            actions: [
                              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
                              ElevatedButton(
                                style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
                                onPressed: () {
                                  controller.removeCourse(course.id);
                                  Navigator.pop(ctx);
                                },
                                child: const Text('Remove', style: TextStyle(color: Colors.white)),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ],
                ),
              );
            }),

          AppSpacing.verticalXl,

          AppButton(
            label: 'Continue to Stages',
            icon: Icons.arrow_forward_rounded,
            isFullWidth: true,
            height: 50,
            onPressed: courses.isNotEmpty ? onNext : null,
          ),
        ],
      ),
    );
  }
}

class _CourseFormDialog extends StatefulWidget {
  final CampusHierarchyDesignerController controller;
  final CourseModel? existingCourse;

  const _CourseFormDialog({
    required this.controller,
    this.existingCourse,
  });

  @override
  State<_CourseFormDialog> createState() => _CourseFormDialogState();
}

class _CourseFormDialogState extends State<_CourseFormDialog> {
  late TextEditingController _nameCtrl;
  late TextEditingController _codeCtrl;
  late TextEditingController _descCtrl;
  late TextEditingController _durCtrl;
  late String _typeSelection;
  int _durationYears = 4;
  String? _validationError;

  bool get _isEditing => widget.existingCourse != null;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.existingCourse?.name ?? '');
    _codeCtrl = TextEditingController(text: widget.existingCourse?.code ?? '');
    _descCtrl = TextEditingController(text: widget.existingCourse?.description ?? '');
    _durCtrl = TextEditingController(text: '4');
    _typeSelection = widget.existingCourse?.type ?? 'Independent';
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _codeCtrl.dispose();
    _descCtrl.dispose();
    _durCtrl.dispose();
    super.dispose();
  }

  String _deriveCode(String name) {
    final clean = name.trim().replaceAll(RegExp(r'[^a-zA-Z0-9]'), '');
    if (clean.isEmpty) return 'CRS';
    if (clean.length <= 3) return clean.toUpperCase();
    return clean.substring(0, 3).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final suggestions = [
      {'name': 'Engineering', 'code': 'ENG'},
      {'name': 'Arts & Science', 'code': 'ARTS'},
      {'name': 'Pre-University', 'code': 'PUC'},
      {'name': 'Management', 'code': 'MGMT'},
      {'name': 'Pharmacy', 'code': 'PHARM'},
      {'name': 'Polytechnic', 'code': 'POLY'},
    ];

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      backgroundColor: isDark ? AppColors.surfaceDark : Colors.white,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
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
                        color: AppColors.primary.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(Icons.school_rounded, color: AppColors.primary, size: 22),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _isEditing ? 'Edit Academic Course' : 'Create Academic Course',
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                            overflow: TextOverflow.ellipsis,
                          ),
                          const Text(
                            'Define a degree stream or academic program',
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
                      final isSelected = _nameCtrl.text == s['name'];
                      return InkWell(
                        onTap: () {
                          setState(() {
                            _nameCtrl.text = s['name']!;
                            _codeCtrl.text = s['code']!;
                            _validationError = null;
                          });
                        },
                        borderRadius: BorderRadius.circular(100),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 150),
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: isSelected ? AppColors.primary : AppColors.primary.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(100),
                            border: Border.all(
                              color: isSelected ? AppColors.primary : AppColors.primary.withValues(alpha: 0.2),
                            ),
                          ),
                          child: Text(
                            s['name']!,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: isSelected ? Colors.white : AppColors.primary,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  AppSpacing.verticalLg,
                ],

                AppTextField(
                  controller: _nameCtrl,
                  label: 'Course Name',
                  hint: 'e.g. Engineering',
                  onChanged: (_) => setState(() => _validationError = null),
                ),
                AppSpacing.verticalMd,
                AppTextField(
                  controller: _codeCtrl,
                  label: 'Course Code',
                  hint: 'e.g. ENG',
                  onChanged: (_) => setState(() => _validationError = null),
                ),
                AppSpacing.verticalMd,
                AppTextField(controller: _descCtrl, label: 'Description (Optional)', hint: 'Optional description'),

                if (!_isEditing) ...[
                  AppSpacing.verticalLg,
                  const Text('Program Structure Type:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textSecondaryLight)),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: InkWell(
                          onTap: () => setState(() => _typeSelection = 'Independent'),
                          borderRadius: BorderRadius.circular(14),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: _typeSelection == 'Independent'
                                  ? AppColors.primary.withValues(alpha: 0.1)
                                  : (isDark ? Colors.white.withValues(alpha: 0.05) : const Color(0xFFF8FAFC)),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: _typeSelection == 'Independent' ? AppColors.primary : (isDark ? Colors.white10 : Colors.grey.shade300),
                                width: _typeSelection == 'Independent' ? 2 : 1,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Icon(Icons.school_outlined, size: 18, color: _typeSelection == 'Independent' ? AppColors.primary : Colors.grey.shade600),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: Text(
                                        'Independent',
                                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: _typeSelection == 'Independent' ? AppColors.primary : null),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Text('Direct admission, standalone degree stream.', style: TextStyle(fontSize: 10.5, color: isDark ? Colors.white60 : Colors.grey.shade600, height: 1.3)),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: InkWell(
                          onTap: () => setState(() => _typeSelection = 'Integrated'),
                          borderRadius: BorderRadius.circular(14),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: _typeSelection == 'Integrated'
                                  ? AppColors.primary.withValues(alpha: 0.1)
                                  : (isDark ? Colors.white.withValues(alpha: 0.05) : const Color(0xFFF8FAFC)),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: _typeSelection == 'Integrated' ? AppColors.primary : (isDark ? Colors.white10 : Colors.grey.shade300),
                                width: _typeSelection == 'Integrated' ? 2 : 1,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Icon(Icons.schema_outlined, size: 18, color: _typeSelection == 'Integrated' ? AppColors.primary : Colors.grey.shade600),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: Text(
                                        'Integrated',
                                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: _typeSelection == 'Integrated' ? AppColors.primary : null),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Text('Multi-stage progression (e.g. PUC to Engineering).', style: TextStyle(fontSize: 10.5, color: isDark ? Colors.white60 : Colors.grey.shade600, height: 1.3)),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (_typeSelection == 'Independent') ...[
                    AppSpacing.verticalLg,
                    const Text('Program Duration (Years):', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textSecondaryLight)),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        InkWell(
                          onTap: () {
                            if (_durationYears > 1) {
                              setState(() {
                                _durationYears--;
                                _durCtrl.text = '$_durationYears';
                              });
                            }
                          },
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: isDark ? Colors.white.withValues(alpha: 0.08) : Colors.grey.shade100,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: isDark ? Colors.white10 : Colors.grey.shade300),
                            ),
                            child: const Icon(Icons.remove_rounded, size: 20, color: AppColors.primary),
                          ),
                        ),
                        const SizedBox(width: 12),
                        SizedBox(
                          width: 70,
                          child: TextField(
                            controller: _durCtrl,
                            keyboardType: TextInputType.number,
                            textAlign: TextAlign.center,
                            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                            onChanged: (val) {
                              final parsed = int.tryParse(val);
                              if (parsed != null && parsed > 0) {
                                setState(() => _durationYears = parsed);
                              }
                            },
                            decoration: InputDecoration(
                              contentPadding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
                              filled: true,
                              fillColor: isDark ? AppColors.surfaceDark : Colors.grey.shade50,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide(color: isDark ? Colors.white24 : Colors.grey.shade300),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        InkWell(
                          onTap: () {
                            setState(() {
                              _durationYears++;
                              _durCtrl.text = '$_durationYears';
                            });
                          },
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: isDark ? Colors.white.withValues(alpha: 0.08) : Colors.grey.shade100,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: isDark ? Colors.white10 : Colors.grey.shade300),
                            ),
                            child: const Icon(Icons.add_rounded, size: 20, color: AppColors.primary),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(_durationYears == 1 ? 'Year' : 'Years', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                      ],
                    ),
                  ],
                ],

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
                      child: AppButton(
                        label: _isEditing ? 'Save Changes' : 'Add Course',
                        icon: Icons.check_rounded,
                        height: 46,
                        onPressed: () {
                          final name = _nameCtrl.text.trim();
                          if (name.isEmpty) {
                            setState(() => _validationError = 'Please enter a course name.');
                            return;
                          }
                          final code = (_codeCtrl.text.trim().isNotEmpty ? _codeCtrl.text.trim() : _deriveCode(name)).toUpperCase();
                          if (widget.controller.hasCourseCode(code, excludeCourseId: widget.existingCourse?.id)) {
                            setState(() => _validationError = 'A course with code "$code" already exists.');
                            return;
                          }
                          if (_isEditing) {
                            widget.controller.updateCourse(
                              widget.existingCourse!.id,
                              name: name,
                              code: code,
                              description: _descCtrl.text.trim(),
                            );
                          } else {
                            widget.controller.addCourse(
                              name: name,
                              code: code,
                              description: _descCtrl.text.trim(),
                              type: _typeSelection,
                              duration: '$_durationYears ${_durationYears == 1 ? 'year' : 'years'}',
                            );
                          }
                          Navigator.pop(context);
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
  }
}
