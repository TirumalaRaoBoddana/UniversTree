import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_colors.dart';
import '../controllers/campus_hierarchy_designer_controller.dart';

class HierarchyProgressHeader extends StatelessWidget {
  const HierarchyProgressHeader({super.key});

  void _showStepMenu(
    BuildContext context,
    CampusHierarchyDesignerController controller,
    List<Map<String, dynamic>> steps,
  ) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).brightness == Brightness.dark ? AppColors.surfaceDark : Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Designer Workflow Steps', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    IconButton(icon: const Icon(Icons.close_rounded), onPressed: () => Navigator.pop(ctx)),
                  ],
                ),
                const SizedBox(height: 8),
                Flexible(
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: steps.length,
                    itemBuilder: (context, index) {
                      final step = steps[index];
                      final isActive = index == controller.currentStep;
                      final isCompleted = index < controller.currentStep;
                      final blockReason = controller.validateStepTransition(index);
                      final isLocked = blockReason != null;

                      return ListTile(
                        onTap: () {
                          Navigator.pop(ctx);
                          if (isLocked) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(blockReason),
                                backgroundColor: AppColors.error,
                                behavior: SnackBarBehavior.floating,
                              ),
                            );
                            return;
                          }
                          controller.setStep(index);
                        },
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        tileColor: isActive ? AppColors.primary.withValues(alpha: 0.1) : null,
                        leading: Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: isActive
                                ? AppColors.primary
                                : (isCompleted
                                    ? AppColors.success.withValues(alpha: 0.15)
                                    : Colors.grey.shade100),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            isLocked
                                ? Icons.lock_outline_rounded
                                : (isCompleted ? Icons.check_rounded : (step['icon'] as IconData)),
                            size: 18,
                            color: isActive
                                ? Colors.white
                                : (isCompleted ? AppColors.success : Colors.grey.shade600),
                          ),
                        ),
                        title: Text(
                          step['label'] as String,
                          style: TextStyle(
                            fontWeight: isActive || isCompleted ? FontWeight.bold : FontWeight.normal,
                            color: isActive
                                ? AppColors.primary
                                : (isLocked ? AppColors.textSecondaryLight : null),
                          ),
                        ),
                        subtitle: Text(step['desc'] as String, style: const TextStyle(fontSize: 12)),
                        trailing: isActive
                            ? Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(100)),
                                child: const Text('CURRENT', style: TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold)),
                              )
                            : null,
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<CampusHierarchyDesignerController>();
    final currentStep = controller.currentStep;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final steps = [
      {'label': '1. Courses', 'desc': 'Academic degree streams', 'icon': Icons.school_rounded},
      {'label': '2. Stages', 'desc': 'Integrated & sequential phases', 'icon': Icons.schema_rounded},
      {'label': '3. Departments', 'desc': 'Academic units & branches', 'icon': Icons.domain_rounded},
      {'label': '4. Sections', 'desc': 'Class groups & enrollments', 'icon': Icons.class_rounded},
      {'label': '5. HOD Details', 'desc': 'Department & stage leadership', 'icon': Icons.supervisor_account_rounded},
      {'label': '6. Invitations', 'desc': 'Secure leadership invitations', 'icon': Icons.mark_email_read_rounded},
      {'label': '7. Final Review', 'desc': 'Structure summary & launch', 'icon': Icons.rocket_launch_rounded},
    ];

    final stepNames = ['Courses', 'Stages', 'Departments', 'Sections', 'HOD Details', 'Invitations', 'Review'];
    final stepIcons = [
      Icons.school_rounded,
      Icons.schema_rounded,
      Icons.domain_rounded,
      Icons.class_rounded,
      Icons.supervisor_account_rounded,
      Icons.mark_email_read_rounded,
      Icons.rocket_launch_rounded,
    ];

    return Container(
      color: isDark ? AppColors.surfaceDark : Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              InkWell(
                onTap: () => _showStepMenu(context, controller, steps),
                borderRadius: BorderRadius.circular(100),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(100),
                    border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(stepIcons[currentStep], size: 15, color: AppColors.primary),
                      const SizedBox(width: 6),
                      Text(
                        'Step ${currentStep + 1} of 7: ${stepNames[currentStep]}',
                        style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: AppColors.primary),
                      ),
                      const SizedBox(width: 4),
                      const Icon(Icons.arrow_drop_down_rounded, size: 18, color: AppColors.primary),
                    ],
                  ),
                ),
              ),
              Text(
                '${((currentStep + 1) / 7 * 100).round()}% Completed',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: List.generate(7, (index) {
              final isActive = index == currentStep;
              final isCompleted = index < currentStep;

              Color segmentColor;
              if (isActive) {
                segmentColor = AppColors.primary;
              } else if (isCompleted) {
                segmentColor = AppColors.success;
              } else {
                segmentColor = isDark ? Colors.white10 : Colors.grey.shade200;
              }

              return Expanded(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  height: isActive ? 4.5 : 3.5,
                  margin: EdgeInsets.only(right: index < 6 ? 4.0 : 0.0),
                  decoration: BoxDecoration(
                    color: segmentColor,
                    borderRadius: BorderRadius.circular(100),
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }
}
