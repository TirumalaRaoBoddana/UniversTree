import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../widgets/app_button.dart';
import '../../../../models/hierarchy/academic_group.dart';
import '../../controllers/institution_setup_controller.dart';

class AcademicGroupsStep extends StatefulWidget {
  const AcademicGroupsStep({super.key});

  @override
  State<AcademicGroupsStep> createState() => _AcademicGroupsStepState();
}

class _AcademicGroupsStepState extends State<AcademicGroupsStep> {
  final TextEditingController _groupController = TextEditingController();

  @override
  void dispose() {
    _groupController.dispose();
    super.dispose();
  }

  void _showAddGroupDialog(BuildContext context, InstitutionSetupController controller) {
    _groupController.clear();
    String? selectedUnitId;
    if (controller.units.isNotEmpty) {
      selectedUnitId = controller.units.first.id;
    }

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: const Text('Add Academic Program'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: _groupController,
                    decoration: const InputDecoration(
                      labelText: 'Program Name',
                      hintText: 'e.g. B.Tech CSE',
                      border: OutlineInputBorder(),
                    ),
                    autofocus: true,
                  ),
                  AppSpacing.verticalMd,
                  if (controller.units.isNotEmpty)
                    DropdownButtonFormField<String>(
                      decoration: const InputDecoration(
                        labelText: 'Department',
                        border: OutlineInputBorder(),
                      ),
                      initialValue: selectedUnitId,
                      items: controller.units.map((u) {
                        return DropdownMenuItem(
                          value: u.id,
                          child: Text(u.name),
                        );
                      }).toList(),
                      onChanged: (val) {
                        setState(() {
                          selectedUnitId = val;
                        });
                      },
                    ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () {
                    if (_groupController.text.isNotEmpty) {
                      controller.addAcademicGroup(
                        _groupController.text,
                        AcademicGroupType.program,
                        unitId: selectedUnitId,
                      );
                      Navigator.pop(ctx);
                    }
                  },
                  child: const Text('Add'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<InstitutionSetupController>();
    final groups = controller.academicGroups;

    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Academic Programs',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          AppSpacing.verticalSm,
          const Text(
            'Add the degree programs, courses, or grades offered by your institution.',
            style: TextStyle(
              color: AppColors.textSecondaryLight,
              fontSize: 14,
            ),
          ),
          AppSpacing.verticalLg,
          Expanded(
            child: groups.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.school_outlined, size: 64, color: AppColors.borderLight),
                        AppSpacing.verticalMd,
                        const Text(
                          'No academic programs added yet.',
                          style: TextStyle(color: AppColors.textSecondaryLight),
                        ),
                        AppSpacing.verticalMd,
                        AppButton(
                          label: 'Add First Program',
                          variant: AppButtonVariant.outline,
                          onPressed: () => _showAddGroupDialog(context, controller),
                        ),
                      ],
                    ),
                  )
                : ListView.separated(
                    itemCount: groups.length,
                    separatorBuilder: (context, index) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final group = groups[index];
                      final deptName = controller.units
                          .where((u) => u.id == group.organizationalUnitId)
                          .map((u) => u.name)
                          .firstOrNull ?? 'No Department';

                      return ListTile(
                        leading: const Icon(Icons.book_rounded, color: AppColors.secondary),
                        title: Text(group.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                        subtitle: Text(deptName, style: const TextStyle(fontSize: 12)),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete_outline, color: AppColors.error),
                          onPressed: () => controller.removeAcademicGroup(group.id),
                        ),
                      );
                    },
                  ),
          ),
          if (groups.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12.0),
              child: AppButton(
                label: 'Add Another Program',
                variant: AppButtonVariant.text,
                icon: Icons.add,
                onPressed: () => _showAddGroupDialog(context, controller),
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
