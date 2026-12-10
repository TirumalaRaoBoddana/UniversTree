import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';
import '../../../models/course_model.dart';
import '../../../models/stage_model.dart';
import '../../../models/department_model.dart';
import '../../../models/section_model.dart';
import '../../../repositories/hierarchy_management_repository.dart';

class LocalHodDraft {
  final String departmentId;
  String fullName;
  String email;
  String phoneNumber;
  String employeeId;
  String designation;
  String employmentType;
  String? invitationId;
  String? invitationToken;
  String invitationStatus; // "not_generated" | "pending" | "accepted" | "failed"

  LocalHodDraft({
    required this.departmentId,
    this.fullName = '',
    this.email = '',
    this.phoneNumber = '',
    this.employeeId = '',
    this.designation = 'Professor',
    this.employmentType = 'full_time',
    this.invitationId,
    this.invitationToken,
    this.invitationStatus = 'not_generated',
  });

  Map<String, dynamic> toMap() {
    return {
      'departmentId': departmentId,
      'fullName': fullName,
      'email': email,
      'phoneNumber': phoneNumber,
      'employeeId': employeeId,
      'designation': designation,
      'employmentType': employmentType,
      'invitationId': invitationId,
      'invitationToken': invitationToken,
      'invitationStatus': invitationStatus,
    };
  }

  factory LocalHodDraft.fromMap(Map<String, dynamic> map) {
    return LocalHodDraft(
      departmentId: map['departmentId'] as String? ?? '',
      fullName: map['fullName'] as String? ?? '',
      email: map['email'] as String? ?? '',
      phoneNumber: map['phoneNumber'] as String? ?? '',
      employeeId: map['employeeId'] as String? ?? '',
      designation: map['designation'] as String? ?? 'Professor',
      employmentType: map['employmentType'] as String? ?? 'full_time',
      invitationId: map['invitationId'] as String?,
      invitationToken: map['invitationToken'] as String?,
      invitationStatus: map['invitationStatus'] as String? ?? 'not_generated',
    );
  }
}

class CampusHierarchyDesignerController extends ChangeNotifier {
  final HierarchyManagementRepository _repository = FirebaseHierarchyManagementRepository();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final String institutionId;

  int _currentStep = 0; // 0: Courses, 1: Depts, 2: Sections, 3: HOD Details, 4: Invitations, 5: Review
  int get currentStep => _currentStep;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  bool _isSavingDraft = false;
  bool get isSavingDraft => _isSavingDraft;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  String? _successMessage;
  String? get successMessage => _successMessage;

  // Selected node for highlighting in forms/preview
  String? _selectedNodeId;
  String? get selectedNodeId => _selectedNodeId;

  // State Collections
  List<CourseModel> _courses = [];
  List<CourseModel> get courses => _courses;

  List<StageModel> _stages = [];
  List<StageModel> get stages => _stages;

  List<DepartmentModel> _departments = [];
  List<DepartmentModel> get departments => _departments;

  List<SectionModel> _sections = [];
  List<SectionModel> get sections => _sections;

  Map<String, LocalHodDraft> _hods = {}; // departmentId -> LocalHodDraft
  Map<String, LocalHodDraft> get hods => _hods;

  CampusHierarchyDesignerController(this.institutionId) {
    loadDraftOrExistingStructure();
  }

  void setStep(int step) {
    if (step >= 0 && step <= 5) {
      _currentStep = step;
      notifyListeners();
    }
  }

  void selectNode(String? nodeId) {
    _selectedNodeId = nodeId;
    notifyListeners();
  }

  void clearMessages() {
    _errorMessage = null;
    _successMessage = null;
    notifyListeners();
  }

  // --- 1. LOAD STRUCTURE / DRAFT ---
  Future<void> loadDraftOrExistingStructure() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      // Check for saved draft first
      final draftDoc = await _firestore
          .collection('colleges')
          .doc(institutionId)
          .collection('config')
          .doc('hierarchy_draft')
          .get();

      if (draftDoc.exists && draftDoc.data() != null) {
        final data = draftDoc.data()!;
        _currentStep = (data['current_step'] as num?)?.toInt() ?? 0;

        final rawCourses = List<Map<String, dynamic>>.from(data['courses'] as List? ?? []);
        _courses = rawCourses.map((m) => CourseModel.fromMap(m, m['id'] as String? ?? const Uuid().v4())).toList();

        final rawStages = List<Map<String, dynamic>>.from(data['stages'] as List? ?? []);
        _stages = rawStages.map((m) => StageModel.fromMap(m, m['id'] as String? ?? const Uuid().v4())).toList();

        final rawDepts = List<Map<String, dynamic>>.from(data['departments'] as List? ?? []);
        _departments = rawDepts.map((m) => DepartmentModel.fromMap(m, m['id'] as String? ?? const Uuid().v4())).toList();

        final rawSections = List<Map<String, dynamic>>.from(data['sections'] as List? ?? []);
        _sections = rawSections.map((m) => SectionModel.fromMap(m, m['id'] as String? ?? const Uuid().v4())).toList();

        final rawHods = Map<String, dynamic>.from(data['hods'] as Map? ?? {});
        _hods = rawHods.map((key, value) => MapEntry(key, LocalHodDraft.fromMap(Map<String, dynamic>.from(value))));
      } else {
        // Otherwise, fetch active collections from Firestore
        _courses = await _repository.getCourses(institutionId);
        _departments = await _repository.getDepartments(institutionId);
        _sections = await _repository.getSections(institutionId);

        for (var dept in _departments) {
          _hods[dept.id] = LocalHodDraft(departmentId: dept.id);
        }
      }
    } catch (e) {
      _errorMessage = 'Failed to load structure: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // --- 2. SAVE DRAFT ---
  Future<void> saveDraft() async {
    _isSavingDraft = true;
    notifyListeners();

    try {
      final draftData = {
        'current_step': _currentStep,
        'courses': _courses.map((c) => c.toMap()..['id'] = c.id).toList(),
        'stages': _stages.map((s) => s.toMap()..['id'] = s.id).toList(),
        'departments': _departments.map((d) => d.toMap()..['id'] = d.id).toList(),
        'sections': _sections.map((s) => s.toMap()..['id'] = s.id).toList(),
        'hods': _hods.map((key, hod) => MapEntry(key, hod.toMap())),
        'updated_at': FieldValue.serverTimestamp(),
      };

      await _firestore
          .collection('colleges')
          .doc(institutionId)
          .collection('config')
          .doc('hierarchy_draft')
          .set(draftData, SetOptions(merge: true));

      _successMessage = 'Draft saved successfully.';
    } catch (e) {
      _errorMessage = 'Failed to save draft: $e';
    } finally {
      _isSavingDraft = false;
      notifyListeners();
    }
  }

  // --- 3. COURSE ACTIONS ---
  void addCourse({
    required String name,
    required String code,
    String description = '',
    String type = 'Independent',
  }) {
    if (name.trim().isEmpty) return;

    final newCourse = CourseModel(
      id: 'course_${const Uuid().v4().substring(0, 8)}',
      institutionId: institutionId,
      name: name.trim(),
      code: code.trim().toUpperCase(),
      description: description.trim(),
      type: type,
    );

    _courses.add(newCourse);
    
    if (type == 'Independent') {
      _stages.add(StageModel(
        id: 'stage_${const Uuid().v4().substring(0, 8)}',
        institutionId: institutionId,
        courseId: newCourse.id,
        name: 'Main Program',
        sequence: 1,
      ));
    } else {
      _stages.add(StageModel(id: 'stage_${const Uuid().v4().substring(0, 8)}', institutionId: institutionId, courseId: newCourse.id, name: 'Pre-University', sequence: 1));
      _stages.add(StageModel(id: 'stage_${const Uuid().v4().substring(0, 8)}', institutionId: institutionId, courseId: newCourse.id, name: 'Undergraduate', sequence: 2));
    }

    _selectedNodeId = newCourse.id;
    notifyListeners();
  }

  void updateCourse(String courseId, {String? name, String? code, String? description, String? type}) {
    final index = _courses.indexWhere((c) => c.id == courseId);
    if (index != -1) {
      _courses[index] = _courses[index].copyWith(
        name: name,
        code: code?.toUpperCase(),
        description: description,
        type: type,
      );
      notifyListeners();
    }
  }

  void addStage({
    required String courseId,
    required String name,
    int sequence = 1,
    String duration = '',
  }) {
    final newStage = StageModel(
      id: 'stage_${const Uuid().v4().substring(0, 8)}',
      institutionId: institutionId,
      courseId: courseId,
      name: name.trim(),
      sequence: sequence,
      duration: duration,
    );
    _stages.add(newStage);
    notifyListeners();
  }

  void updateStage(String stageId, {String? name, int? sequence, String? duration, bool? hasAcademicUnits}) {
    final index = _stages.indexWhere((s) => s.id == stageId);
    if (index != -1) {
      _stages[index] = _stages[index].copyWith(
        name: name,
        sequence: sequence,
        duration: duration,
        hasAcademicUnits: hasAcademicUnits,
      );
      notifyListeners();
    }
  }

  void toggleStageAcademicUnits(String stageId, bool hasUnits) {
    final index = _stages.indexWhere((s) => s.id == stageId);
    if (index != -1) {
      _stages[index] = _stages[index].copyWith(hasAcademicUnits: hasUnits);
      if (!hasUnits) {
        final deptsToRemove = _departments.where((d) => d.stageId == stageId).map((d) => d.id).toList();
        for (var deptId in deptsToRemove) {
          removeDepartment(deptId);
        }
      }
      notifyListeners();
    }
  }

  void reorderStage(String courseId, String stageId, bool moveUp) {
    final courseStages = _stages.where((s) => s.courseId == courseId).toList();
    courseStages.sort((a, b) => a.sequence.compareTo(b.sequence));

    final index = courseStages.indexWhere((s) => s.id == stageId);
    if (index == -1) return;

    final targetIndex = moveUp ? index - 1 : index + 1;
    if (targetIndex < 0 || targetIndex >= courseStages.length) return;

    final currentStage = courseStages[index];
    final targetStage = courseStages[targetIndex];

    final currentSeq = currentStage.sequence;
    final targetSeq = targetStage.sequence;

    updateStage(currentStage.id, sequence: targetSeq);
    updateStage(targetStage.id, sequence: currentSeq);
  }

  void removeStage(String stageId) {
    // Cascading remove departments under this stage
    final deptsToRemove = _departments.where((d) => d.stageId == stageId).map((d) => d.id).toList();
    for (var deptId in deptsToRemove) {
      removeDepartment(deptId);
    }
    _stages.removeWhere((s) => s.id == stageId);
    if (_selectedNodeId == stageId) _selectedNodeId = null;
    notifyListeners();
  }

  void removeCourse(String courseId) {
    // Cascading remove stages and descendants
    final stagesToRemove = _stages.where((s) => s.courseId == courseId).map((s) => s.id).toList();
    for (var stageId in stagesToRemove) {
      removeStage(stageId);
    }

    _courses.removeWhere((c) => c.id == courseId);
    if (_selectedNodeId == courseId) _selectedNodeId = null;
    notifyListeners();
  }

  void setCourseCount(int targetCount) {
    if (targetCount < 0) return;

    if (targetCount > _courses.length) {
      final diff = targetCount - _courses.length;
      final defaultCategories = ['Engineering', 'Arts & Science', 'Management', 'Pre-University', 'Polytechnic', 'Pharmacy'];
      for (int i = 0; i < diff; i++) {
        final num = _courses.length + 1;
        final name = num <= defaultCategories.length ? defaultCategories[num - 1] : 'Course $num';
        final code = name.length >= 3 ? name.substring(0, 3).toUpperCase() : 'CRS$num';
        addCourse(name: name, code: code);
      }
    } else if (targetCount < _courses.length) {
      while (_courses.length > targetCount) {
        removeCourse(_courses.last.id);
      }
    }
  }

  // --- 4. DEPARTMENT ACTIONS ---
  void addDepartment({
    required String courseId,
    required String stageId,
    required String name,
    required String code,
    String description = '',
  }) {
    if (name.trim().isEmpty) return;

    final newDept = DepartmentModel(
      id: 'dept_${const Uuid().v4().substring(0, 8)}',
      institutionId: institutionId,
      courseId: courseId,
      stageId: stageId,
      name: name.trim(),
      code: code.trim().toUpperCase(),
      description: description.trim(),
    );

    _departments.add(newDept);
    _hods[newDept.id] = LocalHodDraft(departmentId: newDept.id);
    _selectedNodeId = newDept.id;
    notifyListeners();
  }

  void updateDepartment(String departmentId, {String? name, String? code, String? description}) {
    final index = _departments.indexWhere((d) => d.id == departmentId);
    if (index != -1) {
      _departments[index] = _departments[index].copyWith(
        name: name,
        code: code?.toUpperCase(),
        description: description,
      );
      notifyListeners();
    }
  }

  void removeDepartment(String departmentId) {
    // Cascading remove sections and HOD
    _sections.removeWhere((s) => s.departmentId == departmentId);
    _hods.remove(departmentId);
    _departments.removeWhere((d) => d.id == departmentId);
    if (_selectedNodeId == departmentId) _selectedNodeId = null;
    notifyListeners();
  }

  void setDepartmentCountForStage(String courseId, String stageId, int targetCount) {
    if (targetCount < 0) return;

    final stageDepts = _departments.where((d) => d.stageId == stageId).toList();
    if (targetCount > stageDepts.length) {
      final diff = targetCount - stageDepts.length;
      final defaultDepts = ['Computer Science', 'Artificial Intelligence', 'Electronics & Communication', 'Mechanical', 'Electrical', 'Civil', 'Mathematics', 'Physics'];
      for (int i = 0; i < diff; i++) {
        final num = stageDepts.length + i + 1;
        final name = (num - 1) < defaultDepts.length ? defaultDepts[num - 1] : 'Department $num';
        final code = name.length >= 3 ? name.replaceAll(' ', '').substring(0, 3).toUpperCase() : 'DEP$num';
        addDepartment(courseId: courseId, stageId: stageId, name: name, code: code);
      }
    } else if (targetCount < stageDepts.length) {
      final toRemove = stageDepts.sublist(targetCount);
      for (var d in toRemove) {
        removeDepartment(d.id);
      }
    }
  }

  // --- 5. SECTION ACTIONS ---
  void addSection({
    required String courseId,
    required String stageId,
    required String departmentId,
    required String name,
    required String code,
    required String academicYear,
    int stageStudyYear = 1,
    int programStudyYear = 1,
    String semester = '1',
  }) {
    if (name.trim().isEmpty) return;

    final newSec = SectionModel(
      id: 'sec_${const Uuid().v4().substring(0, 8)}',
      institutionId: institutionId,
      courseId: courseId,
      stageId: stageId,
      departmentId: departmentId,
      name: name.trim(),
      code: code.trim().toUpperCase(),
      academicYear: academicYear,
      stageStudyYear: stageStudyYear,
      programStudyYear: programStudyYear,
      semester: semester,
    );

    _sections.add(newSec);
    _selectedNodeId = newSec.id;
    notifyListeners();
  }

  void removeSection(String sectionId) {
    _sections.removeWhere((s) => s.id == sectionId);
    if (_selectedNodeId == sectionId) _selectedNodeId = null;
    notifyListeners();
  }

  void setSectionCountForDepartment(String courseId, String stageId, String departmentId, int targetCount, String academicYear) {
    if (targetCount < 0) return;

    final deptSections = _sections.where((s) => s.departmentId == departmentId).toList();
    if (targetCount > deptSections.length) {
      final diff = targetCount - deptSections.length;
      final sectionLabels = ['A', 'B', 'C', 'D', 'E', 'F', 'G'];
      for (int i = 0; i < diff; i++) {
        final num = deptSections.length + i;
        final label = num < sectionLabels.length ? sectionLabels[num] : '${num + 1}';
        addSection(
          courseId: courseId,
          stageId: stageId,
          departmentId: departmentId,
          name: 'Section $label',
          code: 'SEC_$label',
          academicYear: academicYear,
        );
      }
    } else if (targetCount < deptSections.length) {
      final toRemove = deptSections.sublist(targetCount);
      for (var s in toRemove) {
        removeSection(s.id);
      }
    }
  }

  // --- 6. HOD DETAILS ACTIONS ---
  void updateHodDetails(String departmentId, {
    String? fullName,
    String? email,
    String? phoneNumber,
    String? employeeId,
    String? designation,
    String? employmentType,
  }) {
    final hod = _hods.putIfAbsent(departmentId, () => LocalHodDraft(departmentId: departmentId));
    if (fullName != null) hod.fullName = fullName.trim();
    if (email != null) hod.email = email.trim().toLowerCase();
    if (phoneNumber != null) hod.phoneNumber = phoneNumber.trim();
    if (employeeId != null) hod.employeeId = employeeId.trim();
    if (designation != null) hod.designation = designation;
    if (employmentType != null) hod.employmentType = employmentType;
    notifyListeners();
  }

  // --- 7. GENERATE HOD INVITATION LINK VIA BACKEND ---
  Future<void> generateHodInvitation(String departmentId) async {
    final hod = _hods[departmentId];
    final dept = _departments.firstWhere((d) => d.id == departmentId, orElse: () => throw Exception('Department not found'));

    if (hod == null || hod.fullName.isEmpty || hod.email.isEmpty) {
      _errorMessage = 'Please enter HOD full name and official email first.';
      notifyListeners();
      return;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _repository.inviteHod(
        institutionId: institutionId,
        courseId: dept.courseId,
        departmentId: departmentId,
        fullName: hod.fullName,
        email: hod.email,
        designation: hod.designation,
        employmentType: hod.employmentType,
      );

      hod.invitationStatus = 'pending';
      _successMessage = 'HOD Invitation generated and email dispatched to ${hod.email}.';
    } catch (e) {
      hod.invitationStatus = 'failed';
      _errorMessage = 'Failed to generate invitation: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // --- 8. SAVE COMPLETE CAMPUS STRUCTURE ---
  Future<void> saveFinalCampusStructure() async {
    if (_courses.isEmpty || _departments.isEmpty) {
      _errorMessage = 'Hierarchy must contain at least one Course and one Department.';
      notifyListeners();
      return;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final Map<String, String> courseIdMap = {};

      // 1. Create courses in Cloud Firestore and map local IDs to new Firestore IDs
      for (var course in _courses) {
        final newCourseId = await _repository.createCourse(
          institutionId: institutionId,
          name: course.name,
          code: course.code,
          description: course.description,
          type: course.type,
        );
        courseIdMap[course.id] = newCourseId;
      }

      final Map<String, String> deptIdMap = {};

      // 2. Create departments with mapped course IDs
      for (var dept in _departments) {
        final mappedCourseId = courseIdMap[dept.courseId] ?? dept.courseId;
        final newDeptId = await _repository.createDepartment(
          institutionId: institutionId,
          courseId: mappedCourseId,
          name: dept.name,
          code: dept.code,
          description: dept.description,
        );
        deptIdMap[dept.id] = newDeptId;
      }

      // 3. Create sections with mapped course IDs and department IDs
      for (var sec in _sections) {
        final mappedCourseId = courseIdMap[sec.courseId] ?? sec.courseId;
        final mappedDeptId = deptIdMap[sec.departmentId] ?? sec.departmentId;
        await _repository.createSection(
          institutionId: institutionId,
          courseId: mappedCourseId,
          departmentId: mappedDeptId,
          name: sec.name,
          code: sec.code,
          academicYear: sec.academicYear,
          semester: sec.semester,
        );
      }

      // 4. Invite HODs with mapped course IDs and department IDs
      for (var entry in _hods.entries) {
        final localDeptId = entry.key;
        final hod = entry.value;
        if (hod.fullName.isNotEmpty && hod.email.isNotEmpty) {
          final mappedDeptId = deptIdMap[localDeptId] ?? localDeptId;
          final dept = _departments.firstWhere((d) => d.id == localDeptId, orElse: () => throw Exception('Department not found'));
          final mappedCourseId = courseIdMap[dept.courseId] ?? dept.courseId;

          await _repository.inviteHod(
            institutionId: institutionId,
            courseId: mappedCourseId,
            departmentId: mappedDeptId,
            fullName: hod.fullName,
            email: hod.email,
            designation: hod.designation,
            employmentType: hod.employmentType,
          );
        }
      }

      // 5. Mark setup complete on root college document
      await _firestore.collection('colleges').doc(institutionId).set({
        'setup_completed': true,
        'status': 'ACTIVE',
        'updated_at': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      // 6. Clear draft
      await _firestore.collection('colleges').doc(institutionId).collection('config').doc('hierarchy_draft').delete().catchError((_) {});

      _successMessage = 'Campus structure finalized and workspace launched successfully!';
    } catch (e) {
      _errorMessage = 'Failed to finalize structure: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
