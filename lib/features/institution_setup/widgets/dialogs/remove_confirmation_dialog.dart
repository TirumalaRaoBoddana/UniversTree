import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';

class RemoveConfirmationDialog extends StatelessWidget {
  final String title;
  final String itemName;
  final int affectedDepartments;
  final int affectedSections;
  final int affectedHods;
  final VoidCallback onConfirm;

  const RemoveConfirmationDialog({
    super.key,
    required this.title,
    required this.itemName,
    this.affectedDepartments = 0,
    this.affectedSections = 0,
    this.affectedHods = 0,
    required this.onConfirm,
  });

  @override
  Widget build(BuildContext context) {
    final hasCascadingImpact = affectedDepartments > 0 || affectedSections > 0 || affectedHods > 0;

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Row(
        children: [
          const Icon(Icons.warning_amber_rounded, color: AppColors.error),
          const SizedBox(width: 8),
          Flexible(child: Text(title, overflow: TextOverflow.ellipsis)),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Are you sure you want to remove "$itemName"?'),
          if (hasCascadingImpact) ...[
            AppSpacing.verticalMd,
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.error.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.error.withValues(alpha: 0.3)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Cascading Impact:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: AppColors.error)),
                  const SizedBox(height: 4),
                  if (affectedDepartments > 0)
                    Text('• $affectedDepartments Departments will be deleted', style: const TextStyle(fontSize: 12)),
                  if (affectedSections > 0)
                    Text('• $affectedSections Sections will be deleted', style: const TextStyle(fontSize: 12)),
                  if (affectedHods > 0)
                    Text('• $affectedHods HOD details will be removed', style: const TextStyle(fontSize: 12)),
                ],
              ),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.error,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          onPressed: () {
            Navigator.pop(context);
            onConfirm();
          },
          child: const Text('Remove', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        ),
      ],
    );
  }
}
