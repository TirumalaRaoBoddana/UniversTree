import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../models/department_model.dart';
import '../../../../models/stage_model.dart';
import '../../../../models/course_model.dart';
import '../../../../widgets/app_button.dart';
import '../../../../widgets/app_text_field.dart';
import '../../controllers/campus_hierarchy_designer_controller.dart';

class StepHodDetails extends StatefulWidget {
  final VoidCallback onNext;
  final VoidCallback onBack;

  const StepHodDetails({
    super.key,
    required this.onNext,
    required this.onBack,
  });

  @override
  State<StepHodDetails> createState() => _StepHodDetailsState();
}

class _StepHodDetailsState extends State<StepHodDetails> {
  int _activeCourseIndex = 0;

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<CampusHierarchyDesignerController>();
    final courses = controller.courses;
    final departments = controller.departments;
    final stages = controller.stages;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (courses.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(32.0),
          child: Text('No courses available to configure leadership.', style: TextStyle(color: AppColors.textSecondaryLight)),
        ),
      );
    }

    if (_activeCourseIndex >= courses.length) {
      _activeCourseIndex = courses.length - 1;
    }
    if (_activeCourseIndex < 0) _activeCourseIndex = 0;

    final CourseModel activeCourse = courses[_activeCourseIndex];
    final courseStages = stages.where((s) => s.courseId == activeCourse.id).toList();
    courseStages.sort((a, b) => a.sequence.compareTo(b.sequence));

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Step 5: Leadership & Heads (HODs)',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          AppSpacing.verticalXs,
          Text(
            'Assign faculty members responsible for managing each department or direct academic stage. Process one program at a time.',
            style: TextStyle(color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight, fontSize: 13.5),
          ),
          AppSpacing.verticalLg,

          // Horizontal Course Tabs Navigator
          SizedBox(
            height: 48,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: courses.length,
              itemBuilder: (context, index) {
                final course = courses[index];
                final isActive = index == _activeCourseIndex;

                return Padding(
                  padding: const EdgeInsets.only(right: 12.0),
                  child: InkWell(
                    onTap: () {
                      setState(() {
                        _activeCourseIndex = index;
                      });
                    },
                    borderRadius: BorderRadius.circular(100),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(
                        color: isActive ? AppColors.primary : Colors.transparent,
                        borderRadius: BorderRadius.circular(100),
                        border: Border.all(
                          color: isActive ? AppColors.primary : Colors.grey.shade300,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Row(
                        children: [
                          Icon(
                            Icons.school_rounded,
                            size: 16,
                            color: isActive ? Colors.white : Colors.grey.shade600,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            course.code,
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                              color: isActive ? Colors.white : Colors.grey.shade700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          
          AppSpacing.verticalLg,

          // Active Course Leadership Configuration
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: isDark ? AppColors.surfaceDark : Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.primary.withValues(alpha: 0.2), width: 1.5),
              boxShadow: [
                BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 16, offset: const Offset(0, 4)),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.school_rounded, color: AppColors.primary, size: 24),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Active Program', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.textSecondaryLight)),
                          Text(
                            '${activeCourse.name} (${activeCourse.code})',
                            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                const Divider(),
                const SizedBox(height: 20),

                if (courseStages.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(12.0),
                    child: Text('No stages configured. Please go back to Step 2.'),
                  )
                else
                  ...courseStages.map((stage) {
                    final stageDepts = departments.where((d) => d.stageId == stage.id).toList();

                    // DIRECT STAGE COORDINATOR
                    if (!stage.hasAcademicUnits || stageDepts.isEmpty) {
                      final hod = controller.hods[stage.id] ?? LocalHodDraft(departmentId: stage.id);
                      return _StageHodCardItem(
                        key: ValueKey(stage.id),
                        stage: stage,
                        courseName: activeCourse.name,
                        hod: hod,
                        controller: controller,
                      );
                    }

                    // DEPARTMENT HODs
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12.0),
                          child: Row(
                            children: [
                              const Icon(Icons.schema_rounded, color: AppColors.warning, size: 18),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text('Stage: ${stage.name} (Department Leadership)', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.warning)),
                              ),
                            ],
                          ),
                        ),
                        ...stageDepts.map((dept) {
                          final hod = controller.hods[dept.id] ?? LocalHodDraft(departmentId: dept.id);
                          return _HodCardItem(
                            key: ValueKey(dept.id),
                            dept: dept,
                            courseName: activeCourse.name,
                            hod: hod,
                            controller: controller,
                          );
                        }),
                      ],
                    );
                  }),
              ],
            ),
          ),

          AppSpacing.verticalXl,

          Row(
            children: [
              Expanded(
                child: AppButton(
                  label: 'Back',
                  variant: AppButtonVariant.outline,
                  height: 48,
                  onPressed: widget.onBack,
                ),
              ),
              AppSpacing.horizontalMd,
              Expanded(
                child: AppButton(
                  label: _activeCourseIndex < courses.length - 1 ? 'Next Program' : 'Continue to Invitations',
                  height: 48,
                  onPressed: () {
                    final emailErr = controller.validateAllEnteredLeaderEmails();
                    if (emailErr != null) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(emailErr),
                          backgroundColor: AppColors.error,
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                      return;
                    }
                    if (_activeCourseIndex < courses.length - 1) {
                      setState(() => _activeCourseIndex++);
                    } else {
                      widget.onNext();
                    }
                  },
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
  void didUpdateWidget(covariant _HodCardItem oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.dept.id != widget.dept.id) {
      _nameController.text = widget.hod.fullName;
      _emailController.text = widget.hod.email;
      _phoneController.text = widget.hod.phoneNumber;
      _employeeIdController.text = widget.hod.employeeId;
    }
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
    final collegeDomain = widget.controller.collegeDomain;
    
    // Domain validation check
    final email = _emailController.text.trim().toLowerCase();
    bool hasDomainError = false;
    if (email.isNotEmpty && collegeDomain.isNotEmpty) {
      if (!email.endsWith('@$collegeDomain')) {
        hasDomainError = true;
      }
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.secondary.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.supervisor_account_rounded, color: AppColors.secondary, size: 22),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${widget.dept.name} (${widget.dept.code})', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: AppColors.secondary)),
                    const Text('Department Head (HOD)', style: TextStyle(fontSize: 11, color: AppColors.textSecondaryLight)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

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
            hint: collegeDomain.isNotEmpty ? 'jane.doe@$collegeDomain' : 'jane.doe@college.edu.in',
            keyboardType: TextInputType.emailAddress,
            onChanged: (val) {
              setState(() {});
              widget.controller.updateHodDetails(widget.dept.id, email: val);
            },
          ),
          if (hasDomainError)
            Padding(
              padding: const EdgeInsets.only(top: 6, left: 4),
              child: Text(
                'Email must belong to official domain: @$collegeDomain',
                style: const TextStyle(color: AppColors.error, fontSize: 11, fontWeight: FontWeight.bold),
              ),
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
  void didUpdateWidget(covariant _StageHodCardItem oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.stage.id != widget.stage.id) {
      _nameController.text = widget.hod.fullName;
      _emailController.text = widget.hod.email;
      _phoneController.text = widget.hod.phoneNumber;
      _employeeIdController.text = widget.hod.employeeId;
    }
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
    final collegeDomain = widget.controller.collegeDomain;
    
    // Domain validation check
    final email = _emailController.text.trim().toLowerCase();
    bool hasDomainError = false;
    if (email.isNotEmpty && collegeDomain.isNotEmpty) {
      if (!email.endsWith('@$collegeDomain')) {
        hasDomainError = true;
      }
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.warning.withValues(alpha: 0.3)),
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
                    Text(widget.stage.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: AppColors.warning)),
                    const Text('Stage / Program Coordinator', style: TextStyle(fontSize: 11, color: AppColors.textSecondaryLight)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          AppTextField(
            controller: _nameController,
            label: 'Coordinator Full Name',
            hint: 'e.g. Dr. Robert Smith',
            onChanged: (val) => widget.controller.updateHodDetails(widget.stage.id, fullName: val),
          ),
          AppSpacing.verticalMd,
          AppTextField(
            controller: _emailController,
            label: 'Official Email Address',
            hint: collegeDomain.isNotEmpty ? 'robert.smith@$collegeDomain' : 'robert.smith@college.edu.in',
            keyboardType: TextInputType.emailAddress,
            onChanged: (val) {
              setState(() {});
              widget.controller.updateHodDetails(widget.stage.id, email: val);
            },
          ),
          if (hasDomainError)
            Padding(
              padding: const EdgeInsets.only(top: 6, left: 4),
              child: Text(
                'Email must belong to official domain: @$collegeDomain',
                style: const TextStyle(color: AppColors.error, fontSize: 11, fontWeight: FontWeight.bold),
              ),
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
                onChanged: (val) => widget.controller.updateHodDetails(widget.stage.id, phoneNumber: val),
              );

              final employeeIdField = AppTextField(
                controller: _employeeIdController,
                label: 'Employee ID (Optional)',
                hint: 'SC101',
                onChanged: (val) => widget.controller.updateHodDetails(widget.stage.id, employeeId: val),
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
                  if (val != null) widget.controller.updateHodDetails(widget.stage.id, designation: val);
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
                  if (val != null) widget.controller.updateHodDetails(widget.stage.id, employmentType: val);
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