import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../repositories/firebase_auth_repository.dart';
import '../../../routing/app_routes.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/app_card.dart';
import '../../../widgets/app_scaffold.dart';
import '../../../widgets/app_text_field.dart';
import '../controllers/hierarchy_management_controller.dart';

class CollegeAdminDashboardScreen extends StatefulWidget {
  const CollegeAdminDashboardScreen({super.key});

  @override
  State<CollegeAdminDashboardScreen> createState() => _CollegeAdminDashboardScreenState();
}

class _CollegeAdminDashboardScreenState extends State<CollegeAdminDashboardScreen> {
  HierarchyManagementController? _controller;
  bool _initializing = true;

  @override
  void initState() {
    super.initState();
    _initController();
  }

  Future<void> _initController() async {
    try {
      final user = await FirebaseAuthRepository().getCurrentUser();
      if (user != null && user.collegeId.isNotEmpty) {
        if (mounted) {
          setState(() {
            _controller = HierarchyManagementController(user.collegeId);
            _initializing = false;
          });
        }
      } else {
        if (mounted) setState(() => _initializing = false);
      }
    } catch (_) {
      if (mounted) setState(() => _initializing = false);
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_initializing) {
      return const AppScaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (_controller == null) {
      return AppScaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text('Could not determine college admin identity.'),
              AppSpacing.verticalMd,
              AppButton(
                label: 'Sign Out',
                onPressed: () => context.go(AppRoutes.welcome),
              ),
            ],
          ),
        ),
      );
    }

    return ChangeNotifierProvider.value(
      value: _controller!,
      child: DefaultTabController(
        length: 3,
        child: AppScaffold(
          appBar: AppBar(
            title: const Text('College Admin Dashboard'),
            actions: [
              IconButton(
                icon: const Icon(Icons.logout_rounded),
                onPressed: () => context.go(AppRoutes.welcome),
                tooltip: 'Sign Out',
              ),
            ],
            bottom: const TabBar(
              indicatorColor: AppColors.primary,
              labelColor: AppColors.primary,
              tabs: [
                Tab(icon: Icon(Icons.account_tree_rounded), text: 'Hierarchy'),
                Tab(icon: Icon(Icons.supervisor_account_rounded), text: 'HOD & Faculty'),
                Tab(icon: Icon(Icons.book_rounded), text: 'Subjects'),
              ],
            ),
          ),
          body: const TabBarView(
            children: [
              _HierarchyTabView(),
              _HodFacultyTabView(),
              _SubjectsTabView(),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================================
// TAB 1: VISUAL HIERARCHY TREE VIEW
// ============================================================================
class _HierarchyTabView extends StatelessWidget {
  const _HierarchyTabView();

  void _showAddCourseDialog(BuildContext context, HierarchyManagementController controller) {
    final nameCtrl = TextEditingController();
    final codeCtrl = TextEditingController();
    final descCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Create Course'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppTextField(controller: nameCtrl, label: 'Course Name', hint: 'e.g. Engineering'),
            AppSpacing.verticalMd,
            AppTextField(controller: codeCtrl, label: 'Course Code', hint: 'e.g. ENG'),
            AppSpacing.verticalMd,
            AppTextField(controller: descCtrl, label: 'Description', hint: 'Optional description'),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              if (nameCtrl.text.isNotEmpty && codeCtrl.text.isNotEmpty) {
                controller.addCourse(name: nameCtrl.text, code: codeCtrl.text, description: descCtrl.text);
                Navigator.pop(ctx);
              }
            },
            child: const Text('Create'),
          ),
        ],
      ),
    );
  }

  void _showAddDepartmentDialog(BuildContext context, HierarchyManagementController controller, String courseId) {
    final nameCtrl = TextEditingController();
    final codeCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Create Department'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppTextField(controller: nameCtrl, label: 'Department Name', hint: 'e.g. Computer Science'),
            AppSpacing.verticalMd,
            AppTextField(controller: codeCtrl, label: 'Department Code', hint: 'e.g. CSE'),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              if (nameCtrl.text.isNotEmpty && codeCtrl.text.isNotEmpty) {
                controller.addDepartment(courseId: courseId, name: nameCtrl.text, code: codeCtrl.text);
                Navigator.pop(ctx);
              }
            },
            child: const Text('Create'),
          ),
        ],
      ),
    );
  }

  void _showAddSectionDialog(BuildContext context, HierarchyManagementController controller, String courseId, String deptId) {
    final nameCtrl = TextEditingController();
    final codeCtrl = TextEditingController();
    final yearCtrl = TextEditingController(text: '2026-2027');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Create Section'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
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
            onPressed: () {
              if (nameCtrl.text.isNotEmpty && codeCtrl.text.isNotEmpty) {
                controller.addSection(
                  courseId: courseId,
                  departmentId: deptId,
                  name: nameCtrl.text,
                  code: codeCtrl.text,
                  academicYear: yearCtrl.text,
                );
                Navigator.pop(ctx);
              }
            },
            child: const Text('Create'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<HierarchyManagementController>();
    final courses = controller.courses;

    if (controller.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return Padding(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Campus Hierarchy', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              AppButton(
                label: 'Add Course',
                icon: Icons.add,
                height: 38,
                onPressed: () => _showAddCourseDialog(context, controller),
              ),
            ],
          ),
          AppSpacing.verticalMd,
          Expanded(
            child: courses.isEmpty
                ? AppCard(
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.school_outlined, size: 64, color: AppColors.borderLight),
                          AppSpacing.verticalMd,
                          const Text('No courses created yet.', style: TextStyle(fontWeight: FontWeight.bold)),
                          AppSpacing.verticalSm,
                          const Text('Start by adding your first course (e.g., Engineering, Arts & Science).'),
                          AppSpacing.verticalMd,
                          AppButton(
                            label: 'Add Course',
                            onPressed: () => _showAddCourseDialog(context, controller),
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView.builder(
                    itemCount: courses.length,
                    itemBuilder: (context, index) {
                      final course = courses[index];
                      final courseDepts = controller.departments
                          .where((d) => d.courseId == course.id || d.courseId == course.code || d.courseId == course.name)
                          .toList();

                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        child: ExpansionTile(
                          leading: const Icon(Icons.account_balance_rounded, color: AppColors.primary),
                          title: Text('${course.name} (${course.code})', style: const TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: Text('${courseDepts.length} Departments'),
                          trailing: IconButton(
                            icon: const Icon(Icons.add_circle_outline, color: AppColors.primary),
                            tooltip: 'Add Department',
                            onPressed: () => _showAddDepartmentDialog(context, controller, course.id),
                          ),
                          children: courseDepts.map((dept) {
                            final deptSections = controller.sections.where((s) => s.departmentId == dept.id).toList();
                            final hod = controller.facultyProfiles.where((f) => f.userId == dept.hodFacultyId).firstOrNull;

                            return Padding(
                              padding: const EdgeInsets.only(left: 16.0),
                              child: ExpansionTile(
                                leading: const Icon(Icons.domain_rounded, color: AppColors.secondary),
                                title: Text('${dept.name} (${dept.code})', style: const TextStyle(fontWeight: FontWeight.w600)),
                                subtitle: Text(hod != null ? 'HOD: ${hod.fullName}' : 'HOD: Not Appointed', style: TextStyle(color: hod != null ? AppColors.success : AppColors.warning)),
                                trailing: IconButton(
                                  icon: const Icon(Icons.playlist_add_rounded, color: AppColors.secondary),
                                  tooltip: 'Add Section',
                                  onPressed: () => _showAddSectionDialog(context, controller, course.id, dept.id),
                                ),
                                children: deptSections.map((sec) {
                                  return ListTile(
                                    contentPadding: const EdgeInsets.only(left: 32, right: 16),
                                    leading: const Icon(Icons.class_rounded, size: 20),
                                    title: Text(sec.name),
                                    subtitle: Text('Year: ${sec.academicYear} • Sem: ${sec.semester}', style: const TextStyle(fontSize: 11)),
                                  );
                                }).toList(),
                              ),
                            );
                          }).toList(),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// TAB 2: HOD & FACULTY MANAGEMENT
// ============================================================================
class _HodFacultyTabView extends StatelessWidget {
  const _HodFacultyTabView();

  void _showInviteHodDialog(BuildContext context, HierarchyManagementController controller) {
    if (controller.departments.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Create at least one department first.')));
      return;
    }

    final nameCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    String selectedDeptId = controller.departments.first.id;
    String designation = 'Professor';

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Appoint Head of Department (HOD)'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: selectedDeptId,
                decoration: const InputDecoration(labelText: 'Department'),
                items: controller.departments.map((d) => DropdownMenuItem(value: d.id, child: Text('${d.name} (${d.code})'))).toList(),
                onChanged: (val) => setState(() => selectedDeptId = val!),
              ),
              AppSpacing.verticalMd,
              AppTextField(controller: nameCtrl, label: 'Faculty Full Name', hint: 'Dr. Jane Doe'),
              AppSpacing.verticalMd,
              AppTextField(controller: emailCtrl, label: 'Official Email', hint: 'jane.doe@college.edu.in'),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () {
                if (nameCtrl.text.isNotEmpty && emailCtrl.text.isNotEmpty) {
                  final dept = controller.departments.firstWhere((d) => d.id == selectedDeptId);
                  controller.inviteHod(
                    courseId: dept.courseId,
                    departmentId: dept.id,
                    fullName: nameCtrl.text,
                    email: emailCtrl.text,
                    designation: designation,
                  );
                  Navigator.pop(ctx);
                }
              },
              child: const Text('Send Invitation'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<HierarchyManagementController>();
    final facultyList = controller.facultyProfiles;

    return Padding(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Faculty Directory', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              AppButton(
                label: 'Appoint HOD',
                icon: Icons.person_add_alt_1_rounded,
                height: 38,
                onPressed: () => _showInviteHodDialog(context, controller),
              ),
            ],
          ),
          AppSpacing.verticalMd,
          Expanded(
            child: facultyList.isEmpty
                ? AppCard(
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.people_outline_rounded, size: 64, color: AppColors.borderLight),
                          AppSpacing.verticalMd,
                          const Text('No faculty members registered yet.'),
                          AppSpacing.verticalSm,
                          const Text('Appoint HODs or send faculty invitations to build your department directory.'),
                        ],
                      ),
                    ),
                  )
                : ListView.separated(
                    itemCount: facultyList.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final faculty = facultyList[index];
                      final dept = controller.departments.where((d) => d.id == faculty.departmentId).firstOrNull;

                      return ListTile(
                        leading: CircleAvatar(
                          backgroundColor: faculty.isHod ? AppColors.primary : AppColors.secondary,
                          child: Text(faculty.fullName[0].toUpperCase(), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                        ),
                        title: Row(
                          children: [
                            Text(faculty.fullName, style: const TextStyle(fontWeight: FontWeight.bold)),
                            if (faculty.isHod) ...[
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(4)),
                                child: const Text('HOD', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.primary)),
                              ),
                            ],
                          ],
                        ),
                        subtitle: Text('${faculty.designation} • Dept: ${dept?.name ?? 'General'}'),
                        trailing: Text(faculty.officialEmail, style: const TextStyle(fontSize: 12, color: AppColors.textSecondaryLight)),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// TAB 3: SUBJECTS & TEACHING ASSIGNMENTS
// ============================================================================
class _SubjectsTabView extends StatelessWidget {
  const _SubjectsTabView();

  void _showAddSubjectDialog(BuildContext context, HierarchyManagementController controller) {
    if (controller.departments.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Create at least one department first.')));
      return;
    }

    final nameCtrl = TextEditingController();
    final codeCtrl = TextEditingController();
    String selectedDeptId = controller.departments.first.id;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Create Subject'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: selectedDeptId,
                decoration: const InputDecoration(labelText: 'Department'),
                items: controller.departments.map((d) => DropdownMenuItem(value: d.id, child: Text(d.name))).toList(),
                onChanged: (val) => setState(() => selectedDeptId = val!),
              ),
              AppSpacing.verticalMd,
              AppTextField(controller: nameCtrl, label: 'Subject Name', hint: 'e.g. Data Structures'),
              AppSpacing.verticalMd,
              AppTextField(controller: codeCtrl, label: 'Subject Code', hint: 'e.g. CS201'),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () {
                if (nameCtrl.text.isNotEmpty && codeCtrl.text.isNotEmpty) {
                  final dept = controller.departments.firstWhere((d) => d.id == selectedDeptId);
                  controller.addSubject(
                    courseId: dept.courseId,
                    departmentId: dept.id,
                    name: nameCtrl.text,
                    code: codeCtrl.text,
                  );
                  Navigator.pop(ctx);
                }
              },
              child: const Text('Create'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<HierarchyManagementController>();
    final subjects = controller.subjects;

    return Padding(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Academic Subjects', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              AppButton(
                label: 'Add Subject',
                icon: Icons.menu_book_rounded,
                height: 38,
                onPressed: () => _showAddSubjectDialog(context, controller),
              ),
            ],
          ),
          AppSpacing.verticalMd,
          Expanded(
            child: subjects.isEmpty
                ? AppCard(
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.book_outlined, size: 64, color: AppColors.borderLight),
                          AppSpacing.verticalMd,
                          const Text('No academic subjects defined yet.'),
                        ],
                      ),
                    ),
                  )
                : ListView.separated(
                    itemCount: subjects.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final sub = subjects[index];
                      final dept = controller.departments.where((d) => d.id == sub.departmentId).firstOrNull;

                      return ListTile(
                        leading: const Icon(Icons.book_rounded, color: AppColors.primary),
                        title: Text('${sub.name} (${sub.code})', style: const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Text('Dept: ${dept?.name ?? "General"} • Credits: ${sub.credits}'),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
