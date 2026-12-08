import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../widgets/app_button.dart';
import '../../controllers/institution_setup_controller.dart';

class WelcomeStep extends StatelessWidget {
  const WelcomeStep({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<InstitutionSetupController>();

    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.check_circle_outline_rounded,
            size: 80,
            color: AppColors.success,
          ),
          AppSpacing.verticalLg,
          const Text(
            'Your institution has been approved!',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          AppSpacing.verticalMd,
          const Text(
            'Complete the essential setup steps to prepare your campus for students and faculty. We will guide you through organizing your departments and academic structures.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 16,
              color: AppColors.textSecondaryLight,
              height: 1.5,
            ),
          ),
          AppSpacing.verticalXl,
          AppButton(
            label: 'Set Up Your Institution',
            isFullWidth: true,
            onPressed: () {
              controller.nextStep();
            },
          ),
        ],
      ),
    );
  }
}
