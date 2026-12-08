import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../widgets/app_button.dart';
import '../../../../widgets/app_card.dart';
import '../../controllers/campus_hierarchy_designer_controller.dart';

class StepInvitations extends StatelessWidget {
  final VoidCallback onNext;
  final VoidCallback onBack;

  const StepInvitations({
    super.key,
    required this.onNext,
    required this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<CampusHierarchyDesignerController>();
    final departments = controller.departments;
    final hods = controller.hods;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Generate Shareable HOD Invitations',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          AppSpacing.verticalXs,
          Text(
            'Generate secure, single-use invitation links for each department head. Invitations are cryptographically signed on the backend.',
            style: TextStyle(color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight, fontSize: 13.5),
          ),
          AppSpacing.verticalLg,

          if (controller.errorMessage != null)
            Container(
              margin: const EdgeInsets.only(bottom: 16),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.error.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.error.withValues(alpha: 0.3)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.error_outline_rounded, color: AppColors.error),
                  const SizedBox(width: 8),
                  Expanded(child: Text(controller.errorMessage!, style: const TextStyle(color: AppColors.error, fontSize: 13))),
                ],
              ),
            ),

          if (controller.successMessage != null)
            Container(
              margin: const EdgeInsets.only(bottom: 16),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.success.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.success.withValues(alpha: 0.3)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.check_circle_outline_rounded, color: AppColors.success),
                  const SizedBox(width: 8),
                  Expanded(child: Text(controller.successMessage!, style: const TextStyle(color: AppColors.success, fontSize: 13, fontWeight: FontWeight.bold))),
                ],
              ),
            ),

          if (departments.isEmpty)
            AppCard(
              child: const Center(
                child: Padding(
                  padding: EdgeInsets.all(24.0),
                  child: Text('No departments created yet.'),
                ),
              ),
            )
          else
            ...departments.map((dept) {
              final hod = hods[dept.id];
              final hasDetails = hod != null && hod.fullName.isNotEmpty && hod.email.isNotEmpty;
              final isGenerated = hod?.invitationStatus == 'pending';

              return Container(
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.surfaceDark : Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: isDark ? Colors.white10 : Colors.grey.shade200),
                  boxShadow: [
                    BoxShadow(color: Colors.black.withValues(alpha: 0.02), blurRadius: 8, offset: const Offset(0, 2)),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.domain_rounded, color: AppColors.primary, size: 20),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '${dept.name} (${dept.code})',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: isGenerated ? AppColors.success.withValues(alpha: 0.1) : AppColors.warning.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(100),
                          ),
                          child: Text(
                            isGenerated ? 'INVITATION SENT' : 'PENDING INVITATION',
                            style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: isGenerated ? AppColors.success : AppColors.warning),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    if (hasDetails) ...[
                      Text('Recipient: ${hod.fullName} (${hod.email})', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                      Text('Designation: ${hod.designation}', style: const TextStyle(fontSize: 12, color: AppColors.textSecondaryLight)),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: AppButton(
                              label: isGenerated ? 'Resend Invitation' : 'Generate Invitation Link',
                              icon: Icons.mark_email_read_rounded,
                              height: 40,
                              isLoading: controller.isLoading,
                              onPressed: () => controller.generateHodInvitation(dept.id),
                            ),
                          ),
                          if (isGenerated) ...[
                            const SizedBox(width: 8),
                            IconButton.filledTonal(
                              icon: const Icon(Icons.copy_rounded, size: 18),
                              tooltip: 'Copy Invitation Link',
                              onPressed: () {
                                final link = 'https://universtree-3d91e.web.app/auth/activate-faculty?dept=${dept.id}&email=${hod.email}';
                                Clipboard.setData(ClipboardData(text: link));
                                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Invitation link copied to clipboard!')));
                              },
                            ),
                          ],
                        ],
                      ),
                    ] else
                      const Text(
                        'Please fill out HOD details for this department in Step 4 first.',
                        style: TextStyle(fontSize: 12, color: AppColors.warning, fontStyle: FontStyle.italic),
                      ),
                  ],
                ),
              );
            }),

          AppSpacing.verticalLg,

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
                  label: 'Continue to Final Review',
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
}
