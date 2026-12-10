import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../models/course_model.dart';
import '../../../models/stage_model.dart';
import '../../../models/department_model.dart';
import '../../../models/section_model.dart';
import '../../../repositories/firebase_auth_repository.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/app_scaffold.dart';
import '../../../widgets/app_text_field.dart';

class SectionManagementScreen extends StatefulWidget {
  final String institutionId;

  const SectionManagementScreen({
    super.key,
    required this.institutionId,
  });

  @override
  State<SectionManagementScreen> createState() => _SectionManagementScreenState();
}

class _SectionManagementScreenState extends State<SectionManagementScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  bool _loading = true;
  String _institutionId = '';

  String _selectedAcademicYear = '2026-2027';
  CourseModel? _selectedCourse;
  StageModel? _selectedStage;
  DepartmentModel? _selectedDepartment; // Nullable if stage-level section
  int _selectedStudyYear = 1;

  List<CourseModel> _courses = [];
  List<StageModel> _stages = [];
  List<DepartmentModel> _departments = [];
  List<SectionModel> _sections = [];

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  Future<void> _loadInitialData() async {
    setState(() => _loading = true);
    try {
      final user = await FirebaseAuthRepository().getCurrentUser();
      _institutionId = widget.institutionId.isNotEmpty ? widget.institutionId : (user?.collegeId ?? '');

      if (_institutionId.isNotEmpty) {
        final courseSnap = await _firestore
            .collection('colleges')
            .doc(_institutionId)
            .collection('courses')
            .where('status', isEqualTo: 'active')
            .get();
        _courses = courseSnap.docs.map((doc) => CourseModel.fromMap(doc.data(), doc.id)).toList();

        final stageSnap = await _firestore
            .collection('colleges')
            .doc(_institutionId)
            .collection('stages')
            .get();
        _stages = stageSnap.docs.map((doc) => StageModel.fromMap(doc.data(), doc.id)).toList();

        final deptSnap = await _firestore
            .collection('colleges')
            .doc(_institutionId)
            .collection('departments')
            .where('status', isEqualTo: 'active')
            .get();
        _departments = deptSnap.docs.map((doc) => DepartmentModel.fromMap(doc.data(), doc.id)).toList();

        if (_courses.isNotEmpty) {
          _selectedCourse = _courses.first;
          final courseStages = _stages.where((s) => s.courseId == _selectedCourse!.id).toList();
          courseStages.sort((a, b) => a.sequence.compareTo(b.sequence));

          if (courseStages.isNotEmpty) {
            _selectedStage = courseStages.first;
            final stageDepts = _departments.where((d) => d.stageId == _selectedStage!.id).toList();
            _selectedDepartment = stageDepts.isNotEmpty ? stageDepts.first : null;
          }
        }

        await _fetchSections();
      }
    } catch (e) {
      debugPrint('Error loading section management data: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _fetchSections() async {
    if (_institutionId.isEmpty) return;

    Query queryRef = _firestore
        .collection('colleges')
        .doc(_institutionId)
        .collection('sections')
        .where('academic_year', isEqualTo: _selectedAcademicYear);

    if (_selectedCourse != null) {
      queryRef = queryRef.where('course_id', isEqualTo: _selectedCourse!.id);
    }
    if (_selectedStage != null) {
      queryRef = queryRef.where('stage_id', isEqualTo: _selectedStage!.id);
    }
    if (_selectedDepartment != null) {
      queryRef = queryRef.where('department_id', isEqualTo: _selectedDepartment!.id);
    }

    final snap = await queryRef.get();
    if (mounted) {
      setState(() {
        _sections = snap.docs.map((doc) => SectionModel.fromMap(doc.data() as Map<String, dynamic>, doc.id)).toList();
      });
    }
  }

  void _showAddSectionDialog() {
    final nameCtrl = TextEditingController();
    final codeCtrl = TextEditingController();
    final capCtrl = TextEditingController(text: '60');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.class_rounded, color: AppColors.primary),
            SizedBox(width: 8),
            Text('Add New Section'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Context: ${_selectedCourse?.code} • ${_selectedStage?.name} • Year $_selectedStudyYear',
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.primary),
            ),
            AppSpacing.verticalMd,
            AppTextField(controller: nameCtrl, label: 'Section Name', hint: 'e.g. Section A'),
            AppSpacing.verticalMd,
            AppTextField(controller: codeCtrl, label: 'Section Code', hint: 'e.g. SEC_A'),
            AppSpacing.verticalMd,
            AppTextField(controller: capCtrl, label: 'Student Capacity', hint: '60', keyboardType: TextInputType.number),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
            onPressed: () async {
              if (nameCtrl.text.isNotEmpty && _selectedCourse != null && _selectedStage != null) {
                final secRef = _firestore
                    .collection('colleges')
                    .doc(_institutionId)
                    .collection('sections')
                    .doc();

                final newSec = SectionModel(
                  id: secRef.id,
                  institutionId: _institutionId,
                  courseId: _selectedCourse!.id,
                  stageId: _selectedStage!.id,
                  departmentId: _selectedDepartment?.id ?? '',
                  name: nameCtrl.text.trim(),
                  code: codeCtrl.text.isNotEmpty ? codeCtrl.text.trim().toUpperCase() : nameCtrl.text.trim().replaceAll(' ', '').toUpperCase(),
                  academicYear: _selectedAcademicYear,
                  stageStudyYear: _selectedStudyYear,
                  capacity: int.tryParse(capCtrl.text) ?? 60,
                );

                await secRef.set(newSec.toMap());
                if (!ctx.mounted) return;
                Navigator.pop(ctx);
                _fetchSections();
              }
            },
            child: const Text('Add Section', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AppScaffold(
      maxWidth: 1200,
      appBar: AppBar(
        title: const Text('Section & Cohort Management', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => context.pop(),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Context Bar
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.tune_rounded, color: AppColors.primary, size: 18),
                            SizedBox(width: 8),
                            Text('Active Scope & Target Context', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.primary)),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 12,
                          runSpacing: 12,
                          children: [
                            // Academic Year Dropdown
                            DropdownButton<String>(
                              value: _selectedAcademicYear,
                              items: const [
                                DropdownMenuItem(value: '2026-2027', child: Text('AY 2026–2027 (Active)')),
                                DropdownMenuItem(value: '2027-2028', child: Text('AY 2027–2028 (Upcoming)')),
                              ],
                              onChanged: (val) {
                                if (val != null) {
                                  setState(() => _selectedAcademicYear = val);
                                  _fetchSections();
                                }
                              },
                            ),

                            // Program Dropdown
                            if (_courses.isNotEmpty)
                              DropdownButton<CourseModel>(
                                value: _selectedCourse,
                                items: _courses.map((c) => DropdownMenuItem(value: c, child: Text('Program: ${c.name}'))).toList(),
                                onChanged: (c) {
                                  if (c != null) {
                                    setState(() {
                                      _selectedCourse = c;
                                      final courseStages = _stages.where((s) => s.courseId == c.id).toList();
                                      _selectedStage = courseStages.isNotEmpty ? courseStages.first : null;
                                      final stageDepts = _departments.where((d) => d.stageId == _selectedStage?.id).toList();
                                      _selectedDepartment = stageDepts.isNotEmpty ? stageDepts.first : null;
                                    });
                                    _fetchSections();
                                  }
                                },
                              ),

                            // Stage Dropdown
                            if (_selectedCourse != null)
                              DropdownButton<StageModel>(
                                value: _selectedStage,
                                items: _stages.where((s) => s.courseId == _selectedCourse!.id).map((s) => DropdownMenuItem(value: s, child: Text('Stage: ${s.name}'))).toList(),
                                onChanged: (s) {
                                  if (s != null) {
                                    setState(() {
                                      _selectedStage = s;
                                      final stageDepts = _departments.where((d) => d.stageId == s.id).toList();
                                      _selectedDepartment = stageDepts.isNotEmpty ? stageDepts.first : null;
                                    });
                                    _fetchSections();
                                  }
                                },
                              ),

                            // Department Dropdown (If stage has units)
                            if (_selectedStage != null && _selectedStage!.hasAcademicUnits)
                              DropdownButton<DepartmentModel>(
                                value: _selectedDepartment,
                                items: _departments.where((d) => d.stageId == _selectedStage!.id).map((d) => DropdownMenuItem(value: d, child: Text('Dept: ${d.name}'))).toList(),
                                onChanged: (d) {
                                  setState(() => _selectedDepartment = d);
                                  _fetchSections();
                                },
                              ),

                            // Study Year Selector
                            DropdownButton<int>(
                              value: _selectedStudyYear,
                              items: const [
                                DropdownMenuItem(value: 1, child: Text('Study Year 1')),
                                DropdownMenuItem(value: 2, child: Text('Study Year 2')),
                                DropdownMenuItem(value: 3, child: Text('Study Year 3')),
                                DropdownMenuItem(value: 4, child: Text('Study Year 4')),
                              ],
                              onChanged: (y) {
                                if (y != null) {
                                  setState(() => _selectedStudyYear = y);
                                  _fetchSections();
                                }
                              },
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  AppSpacing.verticalLg,

                  // Section Header Row
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Configured Sections (${_sections.length})',
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      AppButton(
                        label: 'Add Section',
                        icon: Icons.add_circle_rounded,
                        height: 42,
                        onPressed: _showAddSectionDialog,
                      ),
                    ],
                  ),

                  AppSpacing.verticalMd,

                  // Sections List / Cards
                  if (_sections.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(32),
                      decoration: BoxDecoration(
                        color: isDark ? AppColors.surfaceDark : Colors.white,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: isDark ? Colors.white10 : Colors.grey.shade200),
                      ),
                      child: const Center(
                        child: Column(
                          children: [
                            Icon(Icons.class_outlined, size: 48, color: AppColors.borderLight),
                            SizedBox(height: 12),
                            Text('No sections configured for this scope.', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                            SizedBox(height: 4),
                            Text('Tap "Add Section" above to create student class groups.'),
                          ],
                        ),
                      ),
                    )
                  else
                    Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: _sections.map((sec) {
                        return Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          decoration: BoxDecoration(
                            color: isDark ? AppColors.surfaceDark : Colors.white,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
                            boxShadow: [
                              BoxShadow(color: Colors.black.withValues(alpha: 0.02), blurRadius: 6, offset: const Offset(0, 2)),
                            ],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.class_rounded, color: AppColors.primary, size: 20),
                              const SizedBox(width: 10),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('${sec.name} (${sec.code})', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                                  Text('Capacity: ${sec.capacity} Students', style: const TextStyle(fontSize: 11, color: AppColors.textSecondaryLight)),
                                ],
                              ),
                              const SizedBox(width: 12),
                              IconButton(
                                icon: const Icon(Icons.delete_outline_rounded, color: AppColors.error, size: 18),
                                onPressed: () async {
                                  await _firestore
                                      .collection('colleges')
                                      .doc(_institutionId)
                                      .collection('sections')
                                      .doc(sec.id)
                                      .delete();
                                  _fetchSections();
                                },
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                ],
              ),
            ),
    );
  }
}
