import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';

class UnsavedChangesDialog extends StatelessWidget {
  final VoidCallback onSaveDraft;
  final VoidCallback onDiscard;

  const UnsavedChangesDialog({
    super.key,
    required this.onSaveDraft,
    required this.onDiscard,
  });

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: const Row(
        children: [
          Icon(Icons.save_as_outlined, color: AppColors.primary),
          SizedBox(width: 8),
          Text('Save draft before leaving?'),
        ],
      ),
      content: const Text(
        'You have unsaved changes in your hierarchy designer. Would you like to save progress as a draft?',
      ),
      actions: [
        TextButton(
          onPressed: () {
            Navigator.pop(context);
            onDiscard();
          },
          child: const Text('Discard', style: TextStyle(color: AppColors.error)),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Keep Editing'),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          onPressed: () {
            Navigator.pop(context);
            onSaveDraft();
          },
          child: const Text('Save Draft', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        ),
      ],
    );
  }
}
