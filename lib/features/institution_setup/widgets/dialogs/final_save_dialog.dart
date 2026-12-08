import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';

class FinalSaveDialog extends StatelessWidget {
  final int totalCourses;
  final int totalDepartments;
  final int totalSections;
  final int pendingInvitations;
  final VoidCallback onConfirm;

  const FinalSaveDialog({
    super.key,
    required this.totalCourses,
    required this.totalDepartments,
    required this.totalSections,
    required this.pendingInvitations,
    required this.onConfirm,
  });

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: const Row(
        children: [
          Icon(Icons.rocket_launch_rounded, color: AppColors.primary),
          SizedBox(width: 8),
          Text('Finalize Campus Structure?'),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('You are about to launch the campus structure on Universtree:'),
          AppSpacing.verticalMd,
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('• $totalCourses Courses', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                Text('• $totalDepartments Departments', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                Text('• $totalSections Sections', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                if (pendingInvitations > 0) ...[
                  const SizedBox(height: 4),
                  Text('• $pendingInvitations HOD invitations pending acceptance', style: const TextStyle(fontSize: 12, color: AppColors.warning)),
                ],
              ],
            ),
          ),
          AppSpacing.verticalSm,
          const Text('You can continue managing invitations and assignments from the dashboard after saving.', style: TextStyle(fontSize: 12, color: AppColors.textSecondaryLight)),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Go Back'),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          onPressed: () {
            Navigator.pop(context);
            onConfirm();
          },
          child: const Text('Finalize & Launch', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        ),
      ],
    );
  }
}
