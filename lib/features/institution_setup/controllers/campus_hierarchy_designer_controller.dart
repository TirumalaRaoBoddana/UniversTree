import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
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
  String get userId => FirebaseAuth.instance.currentUser?.uid ?? '';

  int _currentStep = 0; // 0: Courses, 1: Stages, 2: Depts, 3: Sections, 4: HOD Details, 5: Invitations, 6: Review
  int get currentStep => _currentStep;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  bool _isSavingDraft = false;
  bool get isSavingDraft => _isSavingDraft;

  bool _isDraftLoaded = false; // Guard flag to prevent race condition overwriting draft during boot
  bool get isDraftLoaded => _isDraftLoaded;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  String? _successMessage;
  String? get successMessage => _successMessage;

  String _collegeDomain = '';
  String get collegeDomain => _collegeDomain;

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
    if (step >= 0 && step <= 6) {
      _currentStep = step;
      notifyListeners();
      _saveDraftToFirestore();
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

  // --- 1. LOAD STRUCTURE / DRAFT (4-TIER RECOVERY) ---
  Future<void> loadDraftOrExistingStructure() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      Map<String, dynamic>? data;

      // Tier 1: Local SharedPreferences by User UID
      if (userId.isNotEmpty) {
        try {
          final prefs = await SharedPreferences.getInstance();
          final localStr = prefs.getString('hierarchy_draft_user_$userId');
          if (localStr != null && localStr.isNotEmpty) {
            data = jsonDecode(localStr) as Map<String, dynamic>?;
          }
        } catch (_) {}
      }

      // Tier 2: Local SharedPreferences by Institution ID
      if (data == null) {
        try {
          final prefs = await SharedPreferences.getInstance();
          final localStr = prefs.getString('hierarchy_draft_$institutionId');
          if (localStr != null && localStr.isNotEmpty) {
            data = jsonDecode(localStr) as Map<String, dynamic>?;
          }
        } catch (_) {}
      }

      // Tier 3: Firestore User Draft Document
      if (data == null && userId.isNotEmpty) {
        try {
          final userDraftDoc = await _firestore
              .collection('users')
              .doc(userId)
              .collection('drafts')
              .doc('hierarchy_draft')
              .get();
          if (userDraftDoc.exists && userDraftDoc.data() != null) {
            data = userDraftDoc.data();
          }
        } catch (_) {}
      }

      // Tier 4: Firestore College Draft Document
      if (data == null) {
        try {
          final draftDoc = await _firestore
              .collection('colleges')
              .doc(institutionId)
              .collection('config')
              .doc('hierarchy_draft')
              .get();

          if (draftDoc.exists && draftDoc.data() != null) {
            data = draftDoc.data();
          }
        } catch (_) {}
      }
      
      // Fetch Domain
      try {
        final collegeDoc = await _firestore.collection('colleges').doc(institutionId).get();
        if (collegeDoc.exists && collegeDoc.data() != null) {
          final domain = collegeDoc.data()?['domain'] as String? ?? collegeDoc.data()?['officialDomain'] as String? ?? '';
          if (domain.isNotEmpty) {
            _collegeDomain = domain;
          }
        }
      } catch (_) {}

      if (data != null) {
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
      _isDraftLoaded = true; // Mark draft as loaded safely!
      notifyListeners();
    }
  }

  // --- 2. AUTOMATIC NON-BLOCKING BACKGROUND AUTOSAVE ---
  Future<void> _saveDraftToFirestore() async {
    if (!_isDraftLoaded) return; // CRITICAL: Prevent saving until draft loading has completed!

    try {
      final draftData = {
        'current_step': _currentStep,
        'courses': _courses.map((c) => c.toDraftMap()).toList(),
        'stages': _stages.map((s) => s.toDraftMap()).toList(),
        'departments': _departments.map((d) => d.toDraftMap()).toList(),
        'sections': _sections.map((s) => s.toDraftMap()).toList(),
        'hods': _hods.map((key, hod) => MapEntry(key, hod.toMap())),
      };

      // 1. Save to SharedPreferences locally under BOTH user UID & institutionId
      try {
        final prefs = await SharedPreferences.getInstance();
        final localDataStr = jsonEncode(draftData);
        if (userId.isNotEmpty) {
          await prefs.setString('hierarchy_draft_user_$userId', localDataStr);
        }
        await prefs.setString('hierarchy_draft_$institutionId', localDataStr);
      } catch (e) {
        debugPrint('Local draft save error: $e');
      }
      
      // Inject FieldValue for Firestore writes
      draftData['updated_at'] = FieldValue.serverTimestamp();

      // 2. Save to Firestore under user document
      if (userId.isNotEmpty) {
        await _firestore
            .collection('users')
            .doc(userId)
            .collection('drafts')
            .doc('hierarchy_draft')
            .set(draftData, SetOptions(merge: true))
            .catchError((_) {});
      }

      // 3. Save to Firestore under college document
      await _firestore
          .collection('colleges')
          .doc(institutionId)
          .collection('config')
          .doc('hierarchy_draft')
          .set(draftData, SetOptions(merge: true))
          .catchError((_) {});
    } catch (e) {
      debugPrint('Firestore draft save error: $e');
    }
  }

  Future<void> saveDraft() async {
    await _saveDraftToFirestore();
  }

  // --- 3. COURSE ACTIONS ---
  void addCourse({
    required String name,
    required String code,
    String description = '',
    String type = 'Independent',
    String duration = '4 years',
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
        duration: duration,
      ));
    } else {
      _stages.add(StageModel(id: 'stage_${const Uuid().v4().substring(0, 8)}', institutionId: institutionId, courseId: newCourse.id, name: 'Pre-University', sequence: 1, duration: '2 years'));
      _stages.add(StageModel(id: 'stage_${const Uuid().v4().substring(0, 8)}', institutionId: institutionId, courseId: newCourse.id, name: 'Undergraduate', sequence: 2, duration: '4 years'));
    }

    _selectedNodeId = newCourse.id;
    notifyListeners();
    _saveDraftToFirestore();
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
      _saveDraftToFirestore();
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
    _saveDraftToFirestore();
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
      _saveDraftToFirestore();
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
      _saveDraftToFirestore();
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
    _saveDraftToFirestore();
  }

  void removeStage(String stageId) {
    final deptsToRemove = _departments.where((d) => d.stageId == stageId).map((d) => d.id).toList();
    for (var deptId in deptsToRemove) {
      removeDepartment(deptId);
    }
    _stages.removeWhere((s) => s.id == stageId);
    if (_selectedNodeId == stageId) _selectedNodeId = null;
    notifyListeners();
    _saveDraftToFirestore();
  }

  void removeCourse(String courseId) {
    final stagesToRemove = _stages.where((s) => s.courseId == courseId).map((s) => s.id).toList();
    for (var stageId in stagesToRemove) {
      removeStage(stageId);
    }

    _courses.removeWhere((c) => c.id == courseId);
    if (_selectedNodeId == courseId) _selectedNodeId = null;
    notifyListeners();
    _saveDraftToFirestore();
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
    _saveDraftToFirestore();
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
      _saveDraftToFirestore();
    }
  }

  void removeDepartment(String departmentId) {
    _sections.removeWhere((s) => s.departmentId == departmentId);
    _hods.remove(departmentId);
    _departments.removeWhere((d) => d.id == departmentId);
    if (_selectedNodeId == departmentId) _selectedNodeId = null;
    notifyListeners();
    _saveDraftToFirestore();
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
    _saveDraftToFirestore();
  }

  void removeSection(String sectionId) {
    _sections.removeWhere((s) => s.id == sectionId);
    if (_selectedNodeId == sectionId) _selectedNodeId = null;
    notifyListeners();
    _saveDraftToFirestore();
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
    _saveDraftToFirestore();
  }

  String? _loadingUnitId;
  String? get loadingUnitId => _loadingUnitId;

  // --- 7. GENERATE HOD INVITATION LINK VIA BACKEND ---
  Future<void> generateHodInvitation(String unitId) async {
    final hod = _hods[unitId];

    if (hod == null || hod.fullName.isEmpty || hod.email.isEmpty) {
      _errorMessage = 'Please enter full name and official email first.';
      notifyListeners();
      return;
    }

    _loadingUnitId = unitId;
    _errorMessage = null;
    notifyListeners();

    try {
      // Determine if this is a Department or a Stage Coordinator
      String courseId = '';
      String departmentId = '';
      String stageId = '';

      final dept = _departments.where((d) => d.id == unitId).firstOrNull;
      if (dept != null) {
        courseId = dept.courseId;
        stageId = dept.stageId;
        departmentId = dept.id;
      } else {
        final stage = _stages.where((s) => s.id == unitId).firstOrNull;
        if (stage != null) {
          courseId = stage.courseId;
          stageId = stage.id;
          // For direct stage coordinators, departmentId is empty
          departmentId = '';
        } else {
          throw Exception('Academic unit or stage not found.');
        }
      }

      // In the database architecture, departmentId is nullable/optional.
      // If it's a stage coordinator, pass empty string to the backend function.
      await _repository.inviteHod(
        institutionId: institutionId,
        courseId: courseId,
        departmentId: departmentId,
        fullName: hod.fullName,
        email: hod.email,
        designation: hod.designation,
        employmentType: hod.employmentType,
        stageId: stageId,
      );

      hod.invitationStatus = 'pending';
      _saveDraftToFirestore();
      _successMessage = 'Invitation generated and email dispatched to ${hod.email}.';
    } catch (e) {
      hod.invitationStatus = 'failed';
      _errorMessage = 'Failed to generate invitation: $e';
    } finally {
      _loadingUnitId = null;
      notifyListeners();
    }
  }

  // --- 8. GENERATE BULK HOD INVITATION LINKS FOR A COURSE ---
  Future<void> generateBulkHodInvitations(String courseId) async {
    _loadingUnitId = courseId;
    _errorMessage = null;
    _successMessage = null;
    notifyListeners();

    int successCount = 0;
    int failCount = 0;

    try {
      final courseStages = _stages.where((s) => s.courseId == courseId).toList();
      
      for (var stage in courseStages) {
        final stageDepts = _departments.where((d) => d.stageId == stage.id).toList();

        // Direct Stage Coordinators
        if (!stage.hasAcademicUnits || stageDepts.isEmpty) {
          final hod = _hods[stage.id];
          if (hod != null && hod.fullName.isNotEmpty && hod.email.isNotEmpty) {
            try {
              await _repository.inviteHod(
                institutionId: institutionId,
                courseId: courseId,
                departmentId: '', // Empty for stage coordinators
                fullName: hod.fullName,
                email: hod.email,
                designation: hod.designation,
                employmentType: hod.employmentType,
                stageId: stage.id,
              );
              hod.invitationStatus = 'pending';
              successCount++;
            } catch (e) {
              hod.invitationStatus = 'failed';
              failCount++;
            }
          }
        } else {
          // Department HODs
          for (var dept in stageDepts) {
            final hod = _hods[dept.id];
            if (hod != null && hod.fullName.isNotEmpty && hod.email.isNotEmpty) {
              try {
                await _repository.inviteHod(
                  institutionId: institutionId,
                  courseId: courseId,
                  departmentId: dept.id,
                  fullName: hod.fullName,
                  email: hod.email,
                  designation: hod.designation,
                  employmentType: hod.employmentType,
                  stageId: dept.stageId,
                );
                hod.invitationStatus = 'pending';
                successCount++;
              } catch (e) {
                hod.invitationStatus = 'failed';
                failCount++;
              }
            }
          }
        }
      }

      _saveDraftToFirestore();
      if (successCount > 0) {
        _successMessage = 'Successfully generated $successCount invitation(s).${failCount > 0 ? ' ($failCount failed)' : ''}';
      } else if (failCount > 0) {
        _errorMessage = 'Failed to generate invitations. Please try again.';
      } else {
        _successMessage = 'No new valid coordinators found to invite for this program.';
      }
    } catch (e) {
      _errorMessage = 'Failed to run bulk generation: $e';
    } finally {
      _loadingUnitId = null;
      notifyListeners();
    }
  }

  // --- 9. SAVE COMPLETE CAMPUS STRUCTURE ---
  Future<void> saveFinalCampusStructure() async {
    if (_courses.isEmpty) {
      _errorMessage = 'Hierarchy must contain at least one Academic Program.';
      notifyListeners();
      return;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final Map<String, String> courseIdMap = {};

      // 1. Create courses in Cloud Firestore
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

      final Map<String, String> stageIdMap = {};

      // 2. Create stages in Cloud Firestore
      for (var stage in _stages) {
        final mappedCourseId = courseIdMap[stage.courseId] ?? stage.courseId;
        final newStageId = await _repository.createStage(
          institutionId: institutionId,
          courseId: mappedCourseId,
          name: stage.name,
          sequence: stage.sequence,
          duration: stage.duration,
        );
        stageIdMap[stage.id] = newStageId;
      }

      final Map<String, String> deptIdMap = {};

      // 3. Create departments with mapped course & stage IDs
      for (var dept in _departments) {
        final mappedCourseId = courseIdMap[dept.courseId] ?? dept.courseId;
        final mappedStageId = stageIdMap[dept.stageId] ?? dept.stageId;
        final newDeptId = await _repository.createDepartment(
          institutionId: institutionId,
          courseId: mappedCourseId,
          stageId: mappedStageId,
          name: dept.name,
          code: dept.code,
          description: dept.description,
        );
        deptIdMap[dept.id] = newDeptId;
      }

      // 4. Create sections with mapped course, stage, and department IDs
      for (var sec in _sections) {
        final mappedCourseId = courseIdMap[sec.courseId] ?? sec.courseId;
        final mappedStageId = stageIdMap[sec.stageId] ?? sec.stageId;
        final mappedDeptId = deptIdMap[sec.departmentId] ?? sec.departmentId;
        await _repository.createSection(
          institutionId: institutionId,
          courseId: mappedCourseId,
          stageId: mappedStageId,
          departmentId: mappedDeptId,
          name: sec.name,
          code: sec.code,
          academicYear: sec.academicYear,
          stageStudyYear: sec.stageStudyYear,
          programStudyYear: sec.programStudyYear,
          semester: sec.semester,
        );
      }

      // 5. Invite HODs with mapped course and department IDs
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

      // 6. Mark setup complete on root college document
      await _firestore.collection('colleges').doc(institutionId).set({
        'setup_completed': true,
        'status': 'ACTIVE',
        'updated_at': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      // 7. Clear drafts locally and on Firestore
      await _firestore.collection('colleges').doc(institutionId).collection('config').doc('hierarchy_draft').delete().catchError((_) {});
      if (userId.isNotEmpty) {
        await _firestore.collection('users').doc(userId).collection('drafts').doc('hierarchy_draft').delete().catchError((_) {});
      }
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.remove('hierarchy_draft_$institutionId');
        if (userId.isNotEmpty) {
          await prefs.remove('hierarchy_draft_user_$userId');
        }
      } catch (_) {}

      _successMessage = 'Campus structure finalized and workspace launched successfully!';
    } catch (e) {
      _errorMessage = 'Failed to finalize structure: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
