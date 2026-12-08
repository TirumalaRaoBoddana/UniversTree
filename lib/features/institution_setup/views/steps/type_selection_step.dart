import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../widgets/app_button.dart';
import '../../../../models/hierarchy/institution_setup_state.dart';
import '../../controllers/institution_setup_controller.dart';

class TypeSelectionStep extends StatelessWidget {
  const TypeSelectionStep({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<InstitutionSetupController>();
    final state = controller.setupState!;

    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'What type of institution are you managing?',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          AppSpacing.verticalSm,
          const Text(
            'This helps us provide the best organizational template for your campus.',
            style: TextStyle(
              color: AppColors.textSecondaryLight,
              fontSize: 14,
            ),
          ),
          AppSpacing.verticalLg,
          Expanded(
            child: ListView(
              children: [
                _TypeCard(
                  title: 'Engineering or Technology College',
                  description: 'Organized by Engineering Departments (e.g. CSE, ECE) and B.Tech/M.Tech programs.',
                  icon: Icons.engineering_rounded,
                  isSelected: state.type == InstitutionType.engineering,
                  onTap: () => controller.setInstitutionType(InstitutionType.engineering),
                ),
                _TypeCard(
                  title: 'General Degree College',
                  description: 'Arts, Science, and Commerce colleges with departments and degree programs.',
                  icon: Icons.account_balance_rounded,
                  isSelected: state.type == InstitutionType.degree,
                  onTap: () => controller.setInstitutionType(InstitutionType.degree),
                ),
                _TypeCard(
                  title: 'University',
                  description: 'Large institution potentially with multiple schools, faculties, and campuses.',
                  icon: Icons.school_rounded,
                  isSelected: state.type == InstitutionType.university,
                  onTap: () => controller.setInstitutionType(InstitutionType.university),
                ),
                _TypeCard(
                  title: 'School',
                  description: 'K-12 schools organized by grades and sections.',
                  icon: Icons.escalator_warning_rounded,
                  isSelected: state.type == InstitutionType.school,
                  onTap: () => controller.setInstitutionType(InstitutionType.school),
                ),
                // Additional types can be added here
              ],
            ),
          ),
          AppSpacing.verticalMd,
          Material(
            color: Colors.transparent,
            child: CheckboxListTile(
              title: const Text('My institution has multiple campuses.'),
              value: state.hasMultipleCampuses,
              onChanged: (val) {
                if (val != null) {
                  controller.setHasMultipleCampuses(val);
                }
              },
              controlAffinity: ListTileControlAffinity.leading,
              contentPadding: EdgeInsets.zero,
              activeColor: AppColors.primary,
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
                  label: 'Continue',
                  onPressed: () => controller.nextStep(),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TypeCard extends StatelessWidget {
  final String title;
  final String description;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  const _TypeCard({
    required this.title,
    required this.description,
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: isSelected ? AppColors.primary : AppColors.borderLight,
          width: isSelected ? 2 : 1,
        ),
      ),
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isSelected ? AppColors.primary.withValues(alpha: 0.1) : AppColors.backgroundLight,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  icon,
                  color: isSelected ? AppColors.primary : AppColors.textSecondaryLight,
                ),
              ),
              AppSpacing.horizontalMd,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    AppSpacing.verticalXs,
                    Text(
                      description,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondaryLight,
                      ),
                    ),
                  ],
                ),
              ),
              if (isSelected)
                const Icon(
                  Icons.check_circle_rounded,
                  color: AppColors.primary,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
