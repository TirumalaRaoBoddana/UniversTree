import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../widgets/app_button.dart';
import '../../../../widgets/app_card.dart';

class ProfileReviewStep extends StatelessWidget {
  final VoidCallback onNext;
  final VoidCallback onBack;

  const ProfileReviewStep({
    super.key,
    required this.onNext,
    required this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Step 1: Institutional Credentials',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          AppSpacing.verticalXs,
          Text(
            'Verified platform records and tenant configuration.',
            style: TextStyle(color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight, fontSize: 13),
          ),
          AppSpacing.verticalLg,
          Expanded(
            child: ListView(
              children: [
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: AppColors.success.withValues(alpha: 0.1),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.verified_user_rounded, color: AppColors.success, size: 20),
                          ),
                          const SizedBox(width: 12),
                          const Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Approval Status', style: TextStyle(fontSize: 11, color: AppColors.textSecondaryLight)),
                              Text('APPROVED & PROVISIONED', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.success, fontSize: 13)),
                            ],
                          ),
                        ],
                      ),
                      AppSpacing.verticalMd,
                      const Divider(),
                      AppSpacing.verticalMd,
                      _buildInfoRow('University System', 'Universtree Higher Ed OS'),
                      _buildInfoRow('Administrator Role', 'College Administrator (Root)'),
                      _buildInfoRow('Domain Security', 'TLS / SHA-256 Authenticated'),
                      _buildInfoRow('Data Encryption', 'Firestore Multi-Tenant Isolation'),
                    ],
                  ),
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
                  height: 48,
                  onPressed: onBack,
                ),
              ),
              AppSpacing.horizontalMd,
              Expanded(
                child: AppButton(
                  label: 'Confirm & Continue',
                  height: 48,
                  onPressed: onNext,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: AppColors.textSecondaryLight, fontSize: 13)),
          Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
        ],
      ),
    );
  }
}
