import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../widgets/app_button.dart';

class StepFooterBar extends StatelessWidget {
  final VoidCallback? onBack;
  final VoidCallback? onNext;
  final String? helperText;
  final bool isLastStep;
  final bool isLoading;
  final bool isNextDisabled;

  const StepFooterBar({
    super.key,
    this.onBack,
    this.onNext,
    this.helperText,
    this.isLastStep = false,
    this.isLoading = false,
    this.isNextDisabled = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : Colors.white,
        border: Border(
          top: BorderSide(
            color: isDark ? Colors.white10 : Colors.grey.shade200,
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        child: Row(
          children: [
            if (onBack != null)
              AppButton(
                label: 'Back',
                variant: AppButtonVariant.outline,
                height: 48,
                onPressed: onBack,
              ),
            if (helperText != null && helperText!.isNotEmpty) ...[
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  helperText!,
                  style: const TextStyle(fontSize: 12, color: AppColors.textSecondaryLight),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ] else
              const Spacer(),
            const SizedBox(width: 12),
            AppButton(
              label: isLastStep ? 'Save Campus Structure' : 'Continue',
              icon: isLastStep ? Icons.rocket_launch_rounded : Icons.arrow_forward_rounded,
              height: 48,
              isLoading: isLoading,
              onPressed: isNextDisabled ? null : onNext,
            ),
          ],
        ),
      ),
    );
  }
}
