import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_colors.dart';
import '../controllers/campus_hierarchy_designer_controller.dart';

class HierarchyProgressHeader extends StatelessWidget {
  const HierarchyProgressHeader({super.key});

  void _showStepMenu(BuildContext context, CampusHierarchyDesignerController controller) {
    final steps = [
      {'label': '1. Courses', 'desc': 'Academic degree streams', 'icon': Icons.school_rounded},
      {'label': '2. Stages', 'desc': 'Integrated & sequential phases', 'icon': Icons.schema_rounded},
      {'label': '3. Departments', 'desc': 'Academic units & branches', 'icon': Icons.domain_rounded},
      {'label': '4. Sections', 'desc': 'Class groups & enrollments', 'icon': Icons.class_rounded},
      {'label': '5. HOD Details', 'desc': 'Department leadership profiles', 'icon': Icons.supervisor_account_rounded},
      {'label': '6. Invitations', 'desc': 'Shareable single-use links', 'icon': Icons.mark_email_read_rounded},
      {'label': '7. Final Review', 'desc': 'Structure summary & finalize', 'icon': Icons.rocket_launch_rounded},
    ];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).brightness == Brightness.dark ? AppColors.surfaceDark : Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.75,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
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
            const SizedBox(height: 12),
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Column(
                  children: List.generate(7, (index) {
                    final step = steps[index];
                    final isActive = index == controller.currentStep;
                    final isCompleted = index < controller.currentStep;

                    return ListTile(
                      onTap: () {
                        controller.setStep(index);
                        Navigator.pop(ctx);
                      },
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      tileColor: isActive ? AppColors.primary.withValues(alpha: 0.1) : null,
                      leading: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: isActive
                              ? AppColors.primary
                              : (isCompleted ? AppColors.success.withValues(alpha: 0.15) : Colors.grey.shade100),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          isCompleted ? Icons.check_rounded : (step['icon'] as IconData),
                          size: 18,
                          color: isActive ? Colors.white : (isCompleted ? AppColors.success : Colors.grey.shade600),
                        ),
                      ),
                      title: Text(
                        step['label'] as String,
                        style: TextStyle(
                          fontWeight: isActive || isCompleted ? FontWeight.bold : FontWeight.normal,
                          color: isActive ? AppColors.primary : null,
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
                  }),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<CampusHierarchyDesignerController>();
    final currentStep = controller.currentStep;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final stepNames = ['Courses', 'Stages', 'Departments', 'Sections', 'HOD Details', 'Invitations', 'Review'];
    final stepIcons = [
      Icons.school_rounded,
      Icons.schema_rounded,
      Icons.domain_rounded,
      Icons.class_rounded,
      Icons.supervisor_account_rounded,
      Icons.mark_email_read_rounded,
      Icons.rocket_launch_rounded
    ];

    return Container(
      color: isDark ? AppColors.surfaceDark : Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Column(
        children: [
          // Executive Step Pill Bar
          InkWell(
            onTap: () => _showStepMenu(context, controller),
            borderRadius: BorderRadius.circular(100),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: isDark ? Colors.white.withValues(alpha: 0.05) : const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(100),
                border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(stepIcons[currentStep], size: 16, color: AppColors.primary),
                  const SizedBox(width: 8),
                  Text(
                    'Step ${currentStep + 1} of 7: ${stepNames[currentStep]}',
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.primary),
                  ),
                  const SizedBox(width: 6),
                  const Icon(Icons.unfold_more_rounded, size: 16, color: AppColors.primary),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Modern 7-Segment Progress Tracker Bar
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
                child: Container(
                  height: 4,
                  margin: EdgeInsets.only(right: index < 6 ? 6.0 : 0.0),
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
