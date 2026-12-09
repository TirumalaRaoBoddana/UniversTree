import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_colors.dart';
import '../controllers/campus_hierarchy_designer_controller.dart';

class HierarchyProgressHeader extends StatelessWidget {
  const HierarchyProgressHeader({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<CampusHierarchyDesignerController>();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final steps = [
      {'label': 'Courses', 'icon': Icons.school_rounded},
      {'label': 'Stages', 'icon': Icons.schema_rounded},
      {'label': 'Departments', 'icon': Icons.domain_rounded},
      {'label': 'Sections', 'icon': Icons.class_rounded},
      {'label': 'HOD Details', 'icon': Icons.supervisor_account_rounded},
      {'label': 'Invitations', 'icon': Icons.mark_email_read_rounded},
      {'label': 'Review', 'icon': Icons.rocket_launch_rounded},
    ];

    final currentStep = controller.currentStep;
    final progress = (currentStep + 1) / 7;

    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : Colors.white,
        border: Border(
          bottom: BorderSide(
            color: isDark ? Colors.white10 : Colors.grey.shade200,
          ),
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            child: Row(
              children: List.generate(7, (index) {
                final isActive = index == currentStep;
                final isCompleted = index < currentStep;
                final step = steps[index];

                return GestureDetector(
                  onTap: () => controller.setStep(index),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    curve: Curves.easeInOut,
                    margin: const EdgeInsets.only(right: 10),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: isActive
                          ? AppColors.primary
                          : (isCompleted
                              ? AppColors.success.withValues(alpha: 0.12)
                              : (isDark ? Colors.white.withValues(alpha: 0.05) : const Color(0xFFF8FAFC))),
                      borderRadius: BorderRadius.circular(100),
                      border: Border.all(
                        color: isActive
                            ? AppColors.primary
                            : (isCompleted ? AppColors.success.withValues(alpha: 0.4) : (isDark ? Colors.white10 : Colors.grey.shade300)),
                        width: isActive ? 1.5 : 1,
                      ),
                      boxShadow: isActive
                          ? [
                              BoxShadow(
                                color: AppColors.primary.withValues(alpha: 0.25),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              )
                            ]
                          : [],
                    ),
                    child: Row(
                      children: [
                        if (isCompleted)
                          const Icon(Icons.check_circle_rounded, color: AppColors.success, size: 15)
                        else
                          Icon(
                            step['icon'] as IconData,
                            size: 15,
                            color: isActive ? Colors.white : (isDark ? Colors.white60 : Colors.grey.shade600),
                          ),
                        const SizedBox(width: 6),
                        Text(
                          '${index + 1}. ${step['label']}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: isActive || isCompleted ? FontWeight.bold : FontWeight.w500,
                            color: isActive
                                ? Colors.white
                                : (isCompleted ? AppColors.success : (isDark ? Colors.white70 : Colors.grey.shade700)),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ),
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(100),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 4,
              backgroundColor: isDark ? Colors.white10 : AppColors.borderLight,
              valueColor: const AlwaysStoppedAnimation<Color>(AppColors.primary),
            ),
          ),
        ],
      ),
    );
  }
}
