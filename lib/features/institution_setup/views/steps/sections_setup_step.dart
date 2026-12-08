import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../widgets/app_button.dart';
import '../../../../widgets/app_card.dart';
import '../../../../widgets/app_text_field.dart';
import '../../../college_admin/controllers/hierarchy_management_controller.dart';

class SectionsSetupStep extends StatelessWidget {
  final VoidCallback onNext;
  final VoidCallback onBack;

  const SectionsSetupStep({
    super.key,
    required this.onNext,
    required this.onBack,
  });

  void _showAddSectionDialog(BuildContext context, HierarchyManagementController controller) {
    if (controller.departments.isEmpty) return;

    final nameCtrl = TextEditingController();
    final codeCtrl = TextEditingController();
    final yearCtrl = TextEditingController(text: '2026-2027');
    String selectedDeptId = controller.departments.first.id;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Row(
            children: [
              Icon(Icons.class_rounded, color: AppColors.primary),
              SizedBox(width: 8),
              Text('Create Section'),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: selectedDeptId,
                decoration: const InputDecoration(labelText: 'Under Department'),
                items: controller.departments.map((d) => DropdownMenuItem(value: d.id, child: Text(d.name))).toList(),
                onChanged: (val) => setState(() => selectedDeptId = val!),
              ),
              AppSpacing.verticalMd,
              AppTextField(controller: nameCtrl, label: 'Section Name', hint: 'e.g. Section A'),
              AppSpacing.verticalMd,
              AppTextField(controller: codeCtrl, label: 'Section Code', hint: 'e.g. SEC_A'),
              AppSpacing.verticalMd,
              AppTextField(controller: yearCtrl, label: 'Academic Year', hint: 'e.g. 2026-2027'),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () {
                if (nameCtrl.text.isNotEmpty && codeCtrl.text.isNotEmpty) {
                  final dept = controller.departments.firstWhere((d) => d.id == selectedDeptId);
                  controller.addSection(
                    courseId: dept.courseId,
                    departmentId: dept.id,
                    name: nameCtrl.text,
                    code: codeCtrl.text,
                    academicYear: yearCtrl.text,
                  );
                  Navigator.pop(ctx);
                }
              },
              child: const Text('Create Section', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<HierarchyManagementController>();
    final sections = controller.sections;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Step 4: Sections & Batches', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                  AppSpacing.verticalXs,
                  Text('Structure student sections within your departments.', style: TextStyle(color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight, fontSize: 13)),
                ],
              ),
              AppButton(
                label: 'Add Section',
                icon: Icons.add_rounded,
                height: 38,
                onPressed: () => _showAddSectionDialog(context, controller),
              ),
            ],
          ),
          AppSpacing.verticalLg,
          Expanded(
            child: sections.isEmpty
                ? AppCard(
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.1),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.class_outlined, size: 48, color: AppColors.primary),
                          ),
                          AppSpacing.verticalMd,
                          const Text('No sections created yet.', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                          AppSpacing.verticalXs,
                          const Text('Add sections (e.g., Section A, Section B) or skip to final review.', textAlign: TextAlign.center, style: TextStyle(fontSize: 13, color: AppColors.textSecondaryLight)),
                          AppSpacing.verticalLg,
                          AppButton(
                            label: 'Add First Section',
                            icon: Icons.add_rounded,
                            onPressed: () => _showAddSectionDialog(context, controller),
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView.builder(
                    itemCount: sections.length,
                    itemBuilder: (context, index) {
                      final sec = sections[index];
                      final dept = controller.departments.where((d) => d.id == sec.departmentId).firstOrNull;

                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: isDark ? AppColors.surfaceDark : Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: isDark ? Colors.white10 : Colors.grey.shade200),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 42,
                              height: 42,
                              decoration: BoxDecoration(
                                color: AppColors.primary.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(Icons.class_rounded, color: AppColors.primary, size: 22),
                            ),
                            AppSpacing.horizontalMd,
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('${sec.name} (${sec.code})', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                                  const SizedBox(height: 2),
                                  Text('Dept: ${dept?.name ?? "General"} • Year: ${sec.academicYear}', style: const TextStyle(fontSize: 12, color: AppColors.textSecondaryLight)),
                                ],
                              ),
                            ),
                            const Icon(Icons.check_circle_rounded, color: AppColors.success, size: 20),
                          ],
                        ),
                      );
                    },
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
                  label: 'Continue to Review',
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
