import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../widgets/app_button.dart';
import '../../../../models/hierarchy/organizational_unit.dart';
import '../../controllers/institution_setup_controller.dart';

class OrganizationalUnitsStep extends StatefulWidget {
  const OrganizationalUnitsStep({super.key});

  @override
  State<OrganizationalUnitsStep> createState() => _OrganizationalUnitsStepState();
}

class _OrganizationalUnitsStepState extends State<OrganizationalUnitsStep> {
  final TextEditingController _unitController = TextEditingController();

  @override
  void dispose() {
    _unitController.dispose();
    super.dispose();
  }

  void _showAddUnitDialog(BuildContext context, InstitutionSetupController controller) {
    _unitController.clear();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Department'),
        content: TextField(
          controller: _unitController,
          decoration: const InputDecoration(
            labelText: 'Department Name',
            hintText: 'e.g. Computer Science',
            border: OutlineInputBorder(),
          ),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              if (_unitController.text.isNotEmpty) {
                controller.addUnit(_unitController.text, UnitType.department);
                Navigator.pop(ctx);
              }
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<InstitutionSetupController>();
    final units = controller.units;

    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Departments & Organizational Units',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          AppSpacing.verticalSm,
          const Text(
            'Add the primary departments or faculties for your institution. You can add more later.',
            style: TextStyle(
              color: AppColors.textSecondaryLight,
              fontSize: 14,
            ),
          ),
          AppSpacing.verticalLg,
          Expanded(
            child: units.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.account_tree_outlined, size: 64, color: AppColors.borderLight),
                        AppSpacing.verticalMd,
                        const Text(
                          'You haven\'t added any departments yet.',
                          style: TextStyle(color: AppColors.textSecondaryLight),
                        ),
                        AppSpacing.verticalMd,
                        AppButton(
                          label: 'Add First Department',
                          variant: AppButtonVariant.outline,
                          onPressed: () => _showAddUnitDialog(context, controller),
                        ),
                      ],
                    ),
                  )
                : ListView.separated(
                    itemCount: units.length,
                    separatorBuilder: (context, index) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final unit = units[index];
                      return ListTile(
                        leading: const Icon(Icons.domain_rounded, color: AppColors.primary),
                        title: Text(unit.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                        subtitle: Text(unit.type.name.toUpperCase(), style: const TextStyle(fontSize: 12)),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete_outline, color: AppColors.error),
                          onPressed: () => controller.removeUnit(unit.id),
                        ),
                      );
                    },
                  ),
          ),
          if (units.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12.0),
              child: AppButton(
                label: 'Add Another Department',
                variant: AppButtonVariant.text,
                icon: Icons.add,
                onPressed: () => _showAddUnitDialog(context, controller),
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
