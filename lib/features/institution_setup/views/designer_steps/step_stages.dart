import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../widgets/app_button.dart';
import '../../../../widgets/app_text_field.dart';
import '../../../../models/stage_model.dart';
import '../../controllers/campus_hierarchy_designer_controller.dart';

class StepStages extends StatelessWidget {
  final VoidCallback onNext;
  final VoidCallback onBack;

  const StepStages({
    super.key,
    required this.onNext,
    required this.onBack,
  });

  int _getYearsCount(String durationStr) {
    final clean = durationStr.replaceAll(RegExp(r'[^0-9]'), '');
    final parsed = int.tryParse(clean);
    return (parsed != null && parsed > 0) ? parsed : 1;
  }

  bool _validateStages(BuildContext context, CampusHierarchyDesignerController controller) {
    for (var course in controller.courses) {
      if (course.type == 'Integrated') {
        final courseStages = controller.stages.where((s) => s.courseId == course.id).toList();
        if (courseStages.length < 2) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Integrated Program "${course.name}" requires at least 2 sequential stages (e.g. Pre-University and Engineering).'),
              backgroundColor: AppColors.error,
              behavior: SnackBarBehavior.floating,
            ),
          );
          return false;
        }
      }
    }
    return true;
  }

  void _showStageDialog(
    BuildContext context,
    CampusHierarchyDesignerController controller,
    String courseId, {
    StageModel? existingStage,
  }) {
    showDialog(
      context: context,
      builder: (ctx) => _StageFormDialog(
        controller: controller,
        courseId: courseId,
        existingStage: existingStage,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<CampusHierarchyDesignerController>();
    final courses = controller.courses;
    final stages = controller.stages;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final hasIntegratedCourse = courses.any((c) => c.type == 'Integrated');

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Step 2: Academic Stages',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          AppSpacing.verticalXs,
          Text(
            hasIntegratedCourse
                ? 'Configure sequential stages for your Integrated Programs (minimum 2 stages required). You can reorder stages anytime using the move arrows.'
                : 'Independent courses automatically use a single default "Main Program" stage.',
            style: TextStyle(color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight, fontSize: 13.5),
          ),
          AppSpacing.verticalLg,

          // Iterate through every course
          ...courses.map((course) {
            final courseStages = stages.where((s) => s.courseId == course.id).toList();
            courseStages.sort((a, b) => a.sequence.compareTo(b.sequence));

            final isIntegrated = course.type == 'Integrated';
            final hasFewerThanTwoStages = isIntegrated && courseStages.length < 2;

            return Container(
              margin: const EdgeInsets.only(bottom: 20),
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: isDark ? AppColors.surfaceDark : Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: hasFewerThanTwoStages
                      ? AppColors.error
                      : (isDark ? Colors.white10 : Colors.grey.shade200),
                  width: hasFewerThanTwoStages ? 1.5 : 1,
                ),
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
                          '${course.name} (${course.code})',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: isIntegrated ? AppColors.warning.withValues(alpha: 0.1) : AppColors.success.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(100),
                        ),
                        child: Text(
                          isIntegrated ? 'INTEGRATED' : 'INDEPENDENT',
                          style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: isIntegrated ? AppColors.warning : AppColors.success),
                        ),
                      ),
                      if (isIntegrated) ...[
                        const SizedBox(width: 8),
                        IconButton.filledTonal(
                          icon: const Icon(Icons.add_rounded, size: 20),
                          tooltip: 'Add Stage',
                          style: IconButton.styleFrom(
                            backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                            foregroundColor: AppColors.primary,
                          ),
                          onPressed: () => _showStageDialog(context, controller, course.id),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Divider(),
                  const SizedBox(height: 12),

                  if (!isIntegrated)
                    ...[
                      Builder(builder: (context) {
                        final mainStage = courseStages.firstOrNull;
                        if (mainStage == null) return const SizedBox.shrink();

                        final currentYears = _getYearsCount(mainStage.duration);

                        return Container(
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
                                  const Icon(Icons.check_circle_rounded, size: 18, color: AppColors.success),
                                  const SizedBox(width: 8),
                                  const Expanded(
                                    child: Text(
                                      'Independent Program Duration',
                                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  const Text('Duration:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textSecondaryLight)),
                                  const SizedBox(width: 12),
                                  InkWell(
                                    onTap: () {
                                      if (currentYears > 1) {
                                        controller.updateStage(mainStage.id, duration: '${currentYears - 1} years');
                                      }
                                    },
                                    borderRadius: BorderRadius.circular(8),
                                    child: Container(
                                      padding: const EdgeInsets.all(6),
                                      decoration: BoxDecoration(
                                        color: isDark ? Colors.white.withValues(alpha: 0.08) : Colors.grey.shade200,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: const Icon(Icons.remove_rounded, size: 16, color: AppColors.primary),
                                    ),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 12),
                                    child: Text(
                                      '$currentYears ${currentYears == 1 ? 'Year' : 'Years'}',
                                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                                    ),
                                  ),
                                  InkWell(
                                    onTap: () {
                                      controller.updateStage(mainStage.id, duration: '${currentYears + 1} years');
                                    },
                                    borderRadius: BorderRadius.circular(8),
                                    child: Container(
                                      padding: const EdgeInsets.all(6),
                                      decoration: BoxDecoration(
                                        color: isDark ? Colors.white.withValues(alpha: 0.08) : Colors.grey.shade200,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: const Icon(Icons.add_rounded, size: 16, color: AppColors.primary),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        );
                      }),
                    ]
                  else ...[
                    // List of Stages for this Integrated Course
                    if (hasFewerThanTwoStages)
                      Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.error.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.error.withValues(alpha: 0.3)),
                        ),
                        child: const Row(
                          children: [
                            Icon(Icons.warning_amber_rounded, color: AppColors.error, size: 20),
                            SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Integrated programs require at least 2 stages (e.g. Pre-University & Engineering). Tap "+" above to add stages.',
                                style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.error),
                              ),
                            ),
                          ],
                        ),
                      ),

                    ...courseStages.asMap().entries.map((entry) {
                      final index = entry.key;
                      final stage = entry.value;
                      final isFirst = index == 0;
                      final isLast = index == courseStages.length - 1;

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
                            Container(
                              width: 26,
                              height: 26,
                              decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(8)),
                              child: Center(child: Text('${index + 1}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12))),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(stage.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                                  Text('Duration: ${stage.duration.isEmpty ? 'N/A' : stage.duration}', style: const TextStyle(fontSize: 11, color: AppColors.textSecondaryLight)),
                                ],
                              ),
                            ),
                            // Reorder Up / Down Controls
                            IconButton(
                              icon: Icon(Icons.arrow_upward_rounded, size: 18, color: isFirst ? Colors.grey.shade300 : AppColors.primary),
                              tooltip: 'Move Stage Up',
                              onPressed: isFirst ? null : () => controller.reorderStage(course.id, stage.id, true),
                            ),
                            IconButton(
                              icon: Icon(Icons.arrow_downward_rounded, size: 18, color: isLast ? Colors.grey.shade300 : AppColors.primary),
                              tooltip: 'Move Stage Down',
                              onPressed: isLast ? null : () => controller.reorderStage(course.id, stage.id, false),
                            ),
                            IconButton(
                              icon: const Icon(Icons.edit_outlined, size: 18, color: AppColors.primary),
                              tooltip: 'Edit Stage',
                              onPressed: () => _showStageDialog(context, controller, course.id, existingStage: stage),
                            ),
                            IconButton(
                              icon: const Icon(Icons.close_rounded, size: 18, color: AppColors.error),
                              tooltip: 'Delete Stage',
                              onPressed: () {
                                final deptCount = controller.departments.where((d) => d.stageId == stage.id).length;
                                final secCount = controller.sections.where((s) => s.stageId == stage.id).length;
                                showDialog(
                                  context: context,
                                  builder: (ctx) => AlertDialog(
                                    title: Text('Remove "${stage.name}"?'),
                                    content: Text(
                                      deptCount > 0 || secCount > 0
                                          ? 'This will also remove $deptCount department(s) and $secCount section(s) under this stage.'
                                          : 'Are you sure you want to remove this stage?',
                                    ),
                                    actions: [
                                      TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
                                      ElevatedButton(
                                        style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
                                        onPressed: () {
                                          controller.removeStage(stage.id);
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
                  ],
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
                  label: 'Continue to Departments',
                  height: 48,
                  onPressed: courses.isNotEmpty
                      ? () {
                          if (_validateStages(context, controller)) {
                            onNext();
                          }
                        }
                      : null,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StageFormDialog extends StatefulWidget {
  final CampusHierarchyDesignerController controller;
  final String courseId;
  final StageModel? existingStage;

  const _StageFormDialog({
    required this.controller,
    required this.courseId,
    this.existingStage,
  });

  @override
  State<_StageFormDialog> createState() => _StageFormDialogState();
}

class _StageFormDialogState extends State<_StageFormDialog> {
  late TextEditingController _nameCtrl;
  late TextEditingController _durCtrl;
  late int _durationYears;
  String? _validationError;

  bool get _isEditing => widget.existingStage != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingStage;
    final cleanDigits = (existing?.duration ?? '1').replaceAll(RegExp(r'[^0-9]'), '');
    _durationYears = int.tryParse(cleanDigits) ?? 1;
    if (_durationYears < 1) _durationYears = 1;
    _nameCtrl = TextEditingController(text: existing?.name ?? '');
    _durCtrl = TextEditingController(text: '$_durationYears');
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _durCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final nextSequence = widget.controller.stages.where((s) => s.courseId == widget.courseId).length + 1;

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
                        color: AppColors.primary.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(Icons.schema_rounded, color: AppColors.primary, size: 22),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _isEditing ? 'Edit Academic Stage' : 'Add Academic Stage',
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            _isEditing
                                ? 'Stage #${widget.existingStage!.sequence} in program flow'
                                : 'Auto-assigned Sequence #$nextSequence in program flow',
                            style: const TextStyle(fontSize: 11, color: AppColors.textSecondaryLight),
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

                AppTextField(
                  controller: _nameCtrl,
                  label: 'Stage Name',
                  hint: 'e.g. Pre-University, Engineering',
                  onChanged: (_) => setState(() => _validationError = null),
                ),

                AppSpacing.verticalLg,
                const Text('Stage Duration (Years):', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textSecondaryLight)),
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
                      width: 80,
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
                        label: _isEditing ? 'Save Changes' : 'Add Stage',
                        icon: Icons.check_rounded,
                        height: 46,
                        onPressed: () {
                          final name = _nameCtrl.text.trim();
                          if (name.isEmpty) {
                            setState(() => _validationError = 'Please enter a stage name.');
                            return;
                          }
                          final durStr = '$_durationYears ${_durationYears == 1 ? 'year' : 'years'}';
                          if (_isEditing) {
                            widget.controller.updateStage(
                              widget.existingStage!.id,
                              name: name,
                              duration: durStr,
                            );
                          } else {
                            widget.controller.addStage(
                              courseId: widget.courseId,
                              name: name,
                              sequence: nextSequence,
                              duration: durStr,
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
