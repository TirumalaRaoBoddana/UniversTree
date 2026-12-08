import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../widgets/app_button.dart';
import '../../../../widgets/app_card.dart';
import '../../../../widgets/app_text_field.dart';
import '../../../college_admin/controllers/hierarchy_management_controller.dart';

class DepartmentsSetupStep extends StatelessWidget {
  final VoidCallback onNext;
  final VoidCallback onBack;

  const DepartmentsSetupStep({
    super.key,
    required this.onNext,
    required this.onBack,
  });

  void _showAddDepartmentDialog(BuildContext context, HierarchyManagementController controller) {
    if (controller.courses.isEmpty) return;

    final nameCtrl = TextEditingController();
    final codeCtrl = TextEditingController();
    String selectedCourseId = controller.courses.first.id;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Row(
            children: [
              Icon(Icons.domain_rounded, color: AppColors.secondary),
              SizedBox(width: 8),
              Text('Create Department'),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: selectedCourseId,
                decoration: const InputDecoration(labelText: 'Under Course'),
                items: controller.courses.map((c) => DropdownMenuItem(value: c.id, child: Text(c.name))).toList(),
                onChanged: (val) => setState(() => selectedCourseId = val!),
              ),
              AppSpacing.verticalMd,
              AppTextField(controller: nameCtrl, label: 'Department Name', hint: 'e.g. Computer Science & Engineering'),
              AppSpacing.verticalMd,
              AppTextField(controller: codeCtrl, label: 'Department Code', hint: 'e.g. CSE'),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.secondary,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () {
                if (nameCtrl.text.isNotEmpty && codeCtrl.text.isNotEmpty) {
                  controller.addDepartment(
                    courseId: selectedCourseId,
                    name: nameCtrl.text,
                    code: codeCtrl.text,
                  );
                  Navigator.pop(ctx);
                }
              },
              child: const Text('Create Department', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<HierarchyManagementController>();
    final departments = controller.departments;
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
                  const Text('Step 3: Departments', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                  AppSpacing.verticalXs,
                  Text('Add specialized departments under your created courses.', style: TextStyle(color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight, fontSize: 13)),
                ],
              ),
              AppButton(
                label: 'Add Department',
                icon: Icons.add_rounded,
                height: 38,
                onPressed: () => _showAddDepartmentDialog(context, controller),
              ),
            ],
          ),
          AppSpacing.verticalLg,
          Expanded(
            child: departments.isEmpty
                ? AppCard(
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: AppColors.secondary.withValues(alpha: 0.1),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.domain_outlined, size: 48, color: AppColors.secondary),
                          ),
                          AppSpacing.verticalMd,
                          const Text('No departments created yet.', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                          AppSpacing.verticalXs,
                          const Text('Add departments like "Computer Science", "ECE", or "Mathematics".', textAlign: TextAlign.center, style: TextStyle(fontSize: 13, color: AppColors.textSecondaryLight)),
                          AppSpacing.verticalLg,
                          AppButton(
                            label: 'Add First Department',
                            icon: Icons.add_rounded,
                            onPressed: () => _showAddDepartmentDialog(context, controller),
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView.builder(
                    itemCount: departments.length,
                    itemBuilder: (context, index) {
                      final dept = departments[index];
                      final course = controller.courses.where((c) => c.id == dept.courseId).firstOrNull;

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
                                color: AppColors.secondary.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(Icons.domain_rounded, color: AppColors.secondary, size: 22),
                            ),
                            AppSpacing.horizontalMd,
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('${dept.name} (${dept.code})', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                                  const SizedBox(height: 2),
                                  Text('Course: ${course?.name ?? "General"}', style: const TextStyle(fontSize: 12, color: AppColors.textSecondaryLight)),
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
                  label: 'Continue',
                  height: 48,
                  onPressed: departments.isNotEmpty ? onNext : null,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
