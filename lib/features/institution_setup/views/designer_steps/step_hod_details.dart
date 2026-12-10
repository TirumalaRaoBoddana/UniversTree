import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../models/department_model.dart';
import '../../../../models/stage_model.dart';
import '../../../../widgets/app_button.dart';
import '../../../../widgets/app_card.dart';
import '../../../../widgets/app_text_field.dart';
import '../../controllers/campus_hierarchy_designer_controller.dart';

class StepHodDetails extends StatelessWidget {
  final VoidCallback onNext;
  final VoidCallback onBack;

  const StepHodDetails({
    super.key,
    required this.onNext,
    required this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<CampusHierarchyDesignerController>();
    final departments = controller.departments;
    final stages = controller.stages;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Stages without sub-departments (Stage-level leadership)
    final directStages = stages.where((s) => !s.hasAcademicUnits || departments.where((d) => d.stageId == s.id).isEmpty).toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Assign Leadership & Heads (HODs)',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          AppSpacing.verticalXs,
          Text(
            'Assign faculty members responsible for managing each department or direct academic stage.',
            style: TextStyle(color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight, fontSize: 13.5),
          ),
          AppSpacing.verticalLg,

          if (departments.isEmpty && directStages.isEmpty)
            AppCard(
              child: const Center(
                child: Padding(
                  padding: EdgeInsets.all(24.0),
                  child: Text('Please add academic courses and stages in previous steps first.'),
                ),
              ),
            )
          else ...[
            // Department HODs
            ...departments.map((dept) {
              final hod = controller.hods[dept.id] ?? LocalHodDraft(departmentId: dept.id);
              final course = controller.courses.where((c) => c.id == dept.courseId).firstOrNull;

              return _HodCardItem(
                key: ValueKey(dept.id),
                dept: dept,
                courseName: course?.name ?? 'General',
                hod: hod,
                controller: controller,
              );
            }),

            // Direct Stage Leadership (e.g. PUC HOD / Stage Coordinator)
            ...directStages.map((stage) {
              final hod = controller.hods[stage.id] ?? LocalHodDraft(departmentId: stage.id);
              final course = controller.courses.where((c) => c.id == stage.courseId).firstOrNull;

              return _StageHodCardItem(
                key: ValueKey(stage.id),
                stage: stage,
                courseName: course?.name ?? 'General',
                hod: hod,
                controller: controller,
              );
            }),
          ],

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
                  label: 'Continue to Invitations',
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

class _HodCardItem extends StatefulWidget {
  final DepartmentModel dept;
  final String courseName;
  final LocalHodDraft hod;
  final CampusHierarchyDesignerController controller;

  const _HodCardItem({
    super.key,
    required this.dept,
    required this.courseName,
    required this.hod,
    required this.controller,
  });

  @override
  State<_HodCardItem> createState() => _HodCardItemState();
}

class _HodCardItemState extends State<_HodCardItem> {
  late TextEditingController _nameController;
  late TextEditingController _emailController;
  late TextEditingController _phoneController;
  late TextEditingController _employeeIdController;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.hod.fullName);
    _emailController = TextEditingController(text: widget.hod.email);
    _phoneController = TextEditingController(text: widget.hod.phoneNumber);
    _employeeIdController = TextEditingController(text: widget.hod.employeeId);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _employeeIdController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: isDark ? Colors.white10 : Colors.grey.shade200),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.02), blurRadius: 10, offset: const Offset(0, 3)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.supervisor_account_rounded, color: AppColors.warning, size: 22),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${widget.dept.name} (${widget.dept.code})', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                    Text('Program: ${widget.courseName}', style: const TextStyle(fontSize: 11, color: AppColors.textSecondaryLight)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(),
          const SizedBox(height: 12),

          AppTextField(
            controller: _nameController,
            label: 'HOD Full Name',
            hint: 'Dr. Jane Doe',
            onChanged: (val) => widget.controller.updateHodDetails(widget.dept.id, fullName: val),
          ),
          AppSpacing.verticalMd,
          AppTextField(
            controller: _emailController,
            label: 'Official Email Address',
            hint: 'jane.doe@college.edu.in',
            keyboardType: TextInputType.emailAddress,
            onChanged: (val) => widget.controller.updateHodDetails(widget.dept.id, email: val),
          ),
          AppSpacing.verticalMd,

          LayoutBuilder(
            builder: (context, constraints) {
              final isNarrow = constraints.maxWidth < 420;

              final phoneField = AppTextField(
                controller: _phoneController,
                label: 'Phone Number (Optional)',
                hint: '+91 98765 43210',
                keyboardType: TextInputType.phone,
                onChanged: (val) => widget.controller.updateHodDetails(widget.dept.id, phoneNumber: val),
              );

              final employeeIdField = AppTextField(
                controller: _employeeIdController,
                label: 'Employee ID (Optional)',
                hint: 'CSE101',
                onChanged: (val) => widget.controller.updateHodDetails(widget.dept.id, employeeId: val),
              );

              if (isNarrow) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    phoneField,
                    AppSpacing.verticalMd,
                    employeeIdField,
                  ],
                );
              }

              return Row(
                children: [
                  Expanded(child: phoneField),
                  AppSpacing.horizontalMd,
                  Expanded(child: employeeIdField),
                ],
              );
            },
          ),

          AppSpacing.verticalMd,

          LayoutBuilder(
            builder: (context, constraints) {
              final isNarrow = constraints.maxWidth < 420;

              final designationDropdown = DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue: widget.hod.designation,
                decoration: const InputDecoration(labelText: 'Designation'),
                items: const [
                  DropdownMenuItem(value: 'Professor', child: Text('Professor', overflow: TextOverflow.ellipsis)),
                  DropdownMenuItem(value: 'Associate Professor', child: Text('Associate Professor', overflow: TextOverflow.ellipsis)),
                  DropdownMenuItem(value: 'Assistant Professor', child: Text('Assistant Professor', overflow: TextOverflow.ellipsis)),
                  DropdownMenuItem(value: 'Lecturer', child: Text('Lecturer', overflow: TextOverflow.ellipsis)),
                ],
                onChanged: (val) {
                  if (val != null) widget.controller.updateHodDetails(widget.dept.id, designation: val);
                },
              );

              final employmentDropdown = DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue: widget.hod.employmentType,
                decoration: const InputDecoration(labelText: 'Employment Type'),
                items: const [
                  DropdownMenuItem(value: 'full_time', child: Text('Full-time', overflow: TextOverflow.ellipsis)),
                  DropdownMenuItem(value: 'part_time', child: Text('Part-time', overflow: TextOverflow.ellipsis)),
                  DropdownMenuItem(value: 'contract', child: Text('Contract', overflow: TextOverflow.ellipsis)),
                  DropdownMenuItem(value: 'visiting', child: Text('Visiting', overflow: TextOverflow.ellipsis)),
                ],
                onChanged: (val) {
                  if (val != null) widget.controller.updateHodDetails(widget.dept.id, employmentType: val);
                },
              );

              if (isNarrow) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    designationDropdown,
                    AppSpacing.verticalMd,
                    employmentDropdown,
                  ],
                );
              }

              return Row(
                children: [
                  Expanded(child: designationDropdown),
                  AppSpacing.horizontalMd,
                  Expanded(child: employmentDropdown),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _StageHodCardItem extends StatefulWidget {
  final StageModel stage;
  final String courseName;
  final LocalHodDraft hod;
  final CampusHierarchyDesignerController controller;

  const _StageHodCardItem({
    super.key,
    required this.stage,
    required this.courseName,
    required this.hod,
    required this.controller,
  });

  @override
  State<_StageHodCardItem> createState() => _StageHodCardItemState();
}

class _StageHodCardItemState extends State<_StageHodCardItem> {
  late TextEditingController _nameController;
  late TextEditingController _emailController;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.hod.fullName);
    _emailController = TextEditingController(text: widget.hod.email);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: isDark ? Colors.white10 : Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.schema_rounded, color: AppColors.warning, size: 22),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Stage Coordinator: ${widget.stage.name}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                    Text('Program: ${widget.courseName}', style: const TextStyle(fontSize: 11, color: AppColors.textSecondaryLight)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(),
          const SizedBox(height: 12),

          AppTextField(
            controller: _nameController,
            label: 'Stage Coordinator Full Name',
            hint: 'e.g. Dr. Robert Smith',
            onChanged: (val) => widget.controller.updateHodDetails(widget.stage.id, fullName: val),
          ),
          AppSpacing.verticalMd,
          AppTextField(
            controller: _emailController,
            label: 'Official Email Address',
            hint: 'robert.smith@college.edu.in',
            keyboardType: TextInputType.emailAddress,
            onChanged: (val) => widget.controller.updateHodDetails(widget.stage.id, email: val),
          ),
        ],
      ),
    );
  }
}
