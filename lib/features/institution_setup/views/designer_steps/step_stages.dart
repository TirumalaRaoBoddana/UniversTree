import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../widgets/app_button.dart';
import '../../../../widgets/app_text_field.dart';
import '../../controllers/campus_hierarchy_designer_controller.dart';

class StepStages extends StatelessWidget {
  final VoidCallback onNext;
  final VoidCallback onBack;

  const StepStages({
    super.key,
    required this.onNext,
    required this.onBack,
  });

  void _showAddStageDialog(BuildContext context, CampusHierarchyDesignerController controller, String courseId) {
    final nameCtrl = TextEditingController();
    final seqCtrl = TextEditingController(text: '${controller.stages.where((s) => s.courseId == courseId).length + 1}');
    final durCtrl = TextEditingController(text: '1 year');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.schema_rounded, color: AppColors.primary),
            SizedBox(width: 8),
            Flexible(child: Text('Add Academic Stage', overflow: TextOverflow.ellipsis)),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppTextField(controller: nameCtrl, label: 'Stage Name', hint: 'e.g. Undergrad, Pre-University'),
              AppSpacing.verticalMd,
              Row(
                children: [
                  Expanded(
                    child: AppTextField(
                      controller: seqCtrl,
                      label: 'Sequence',
                      hint: '1, 2, 3...',
                      keyboardType: TextInputType.number,
                    ),
                  ),
                  AppSpacing.horizontalMd,
                  Expanded(
                    child: AppTextField(controller: durCtrl, label: 'Duration', hint: 'e.g. 2 years'),
                  ),
                ],
              ),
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
                controller.addStage(
                  courseId: courseId,
                  name: nameCtrl.text,
                  sequence: int.tryParse(seqCtrl.text) ?? 1,
                  duration: durCtrl.text,
                );
                Navigator.pop(ctx);
              }
            },
            child: const Text('Add Stage', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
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
                ? 'Configure sequential stages for your Integrated Programs. Independent courses automatically use a single default "Main Program" stage.'
                : 'Independent courses automatically use a single default "Main Program" stage. No complex configuration required here.',
            style: TextStyle(color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight, fontSize: 13.5),
          ),
          AppSpacing.verticalLg,

          // Iterate through every course
          ...courses.map((course) {
            final courseStages = stages.where((s) => s.courseId == course.id).toList();
            courseStages.sort((a, b) => a.sequence.compareTo(b.sequence));
            
            final isIntegrated = course.type == 'Integrated';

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
                          onPressed: () => _showAddStageDialog(context, controller, course.id),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Divider(),
                  const SizedBox(height: 12),

                  if (!isIntegrated)
                    Padding(
                      padding: const EdgeInsets.all(8.0),
                      child: Row(
                        children: [
                          const Icon(Icons.check_circle_outline_rounded, size: 16, color: AppColors.success),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Standard independent program. Using default single stage "${courseStages.firstOrNull?.name ?? 'Main Program'}".',
                              style: const TextStyle(fontSize: 12, color: AppColors.textSecondaryLight),
                            ),
                          ),
                        ],
                      ),
                    )
                  else ...[
                    // List of Stages for this Integrated Course
                    if (courseStages.isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(8.0),
                        child: Text('No stages configured. Integrated programs require at least 2 stages.', style: TextStyle(fontSize: 12, color: AppColors.warning)),
                      )
                    else
                      ...courseStages.map((stage) {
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
                                width: 24,
                                height: 24,
                                decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(6)),
                                child: Center(child: Text('${stage.sequence}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12))),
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
                              IconButton(
                                icon: const Icon(Icons.close_rounded, size: 18, color: AppColors.error),
                                onPressed: () => controller.removeStage(stage.id),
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
