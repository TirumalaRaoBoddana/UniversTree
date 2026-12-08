import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../widgets/app_button.dart';
import '../../controllers/institution_setup_controller.dart';

class ReviewStep extends StatelessWidget {
  const ReviewStep({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<InstitutionSetupController>();

    final bool canComplete = controller.units.isNotEmpty;

    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Review & Activate',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          AppSpacing.verticalSm,
          const Text(
            'Please review your setup checklist. Once activated, students and faculty can begin onboarding.',
            style: TextStyle(
              color: AppColors.textSecondaryLight,
              fontSize: 14,
            ),
          ),
          AppSpacing.verticalLg,
          Expanded(
            child: ListView(
              children: [
                _ChecklistItem(
                  title: 'Institution Profile Reviewed',
                  isCompleted: true,
                ),
                _ChecklistItem(
                  title: 'Organizational Structure Configured',
                  isCompleted: controller.units.isNotEmpty,
                  description: controller.units.isEmpty ? 'You need to add at least one department/unit.' : '${controller.units.length} units configured.',
                ),
                _ChecklistItem(
                  title: 'Academic Groups Configured',
                  isCompleted: controller.academicGroups.isNotEmpty,
                  description: controller.academicGroups.isEmpty ? 'Optional: No programs added.' : '${controller.academicGroups.length} programs configured.',
                ),
                _ChecklistItem(
                  title: 'Security and Configuration Checks',
                  isCompleted: true, // Mocked backend check
                ),
              ],
            ),
          ),
          AppSpacing.verticalMd,
          Row(
            children: [
              Expanded(
                child: AppButton(
                  label: 'Back',
                  variant: AppButtonVariant.outline,
                  onPressed: () => controller.previousStep(),
                ),
              ),
              AppSpacing.horizontalMd,
              Expanded(
                child: AppButton(
                  label: 'Complete Setup',
                  isLoading: controller.isLoading,
                  onPressed: canComplete ? () => controller.completeSetup() : null,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ChecklistItem extends StatelessWidget {
  final String title;
  final String? description;
  final bool isCompleted;

  const _ChecklistItem({
    required this.title,
    this.description,
    required this.isCompleted,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(
        isCompleted ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
        color: isCompleted ? AppColors.success : AppColors.textMutedLight,
        size: 28,
      ),
      title: Text(
        title,
        style: TextStyle(
          fontWeight: isCompleted ? FontWeight.w600 : FontWeight.w500,
          color: isCompleted ? AppColors.textPrimaryLight : AppColors.textSecondaryLight,
        ),
      ),
      subtitle: description != null ? Text(description!, style: const TextStyle(fontSize: 12)) : null,
    );
  }
}
