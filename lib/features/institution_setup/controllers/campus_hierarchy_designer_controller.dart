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

  JsonMap toMap() {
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

  factory LocalHodDraft.fromMap(JsonMap map) {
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

  bool _isDisposed = false;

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

  Map<String, LocalHodDraft> _hods = {}; // departmentId or stageId -> LocalHodDraft
  Map<String, LocalHodDraft> get hods => _hods;

  // Derived leadership helpers (supports both Department HODs & Direct Stage Coordinators)
  List<StageModel> get directCoordinatorStages {
    return _stages.where((stage) {
      if (!stage.hasAcademicUnits) return true;
      return _departments.where((d) => d.stageId == stage.id).isEmpty;
    }).toList();
  }

  int get totalRequiredLeaders => _departments.length + directCoordinatorStages.length;

  int get configuredLeadersCount {
    int count = 0;
    for (final dept in _departments) {
      final hod = _hods[dept.id];
      if (hod != null && hod.fullName.isNotEmpty && isValidLeaderEmail(hod.email)) {
        count++;
      }
    }
    for (final stage in directCoordinatorStages) {
      final hod = _hods[stage.id];
      if (hod != null && hod.fullName.isNotEmpty && isValidLeaderEmail(hod.email)) {
        count++;
      }
    }
    return count;
  }

  int get pendingInvitationsCount {
    final activeUnitIds = <String>{
      ..._departments.map((d) => d.id),
      ...directCoordinatorStages.map((s) => s.id),
    };
    return activeUnitIds.where((id) => _hods[id]?.invitationStatus == 'pending').length;
  }

  CampusHierarchyDesignerController(this.institutionId) {
    loadDraftOrExistingStructure();
  }

  void _safeNotify() {
    if (!_isDisposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }

  String? validateStepTransition(int targetStep) {
    if (targetStep <= _currentStep) return null;
    if (targetStep >= 1 && _courses.isEmpty) {
      return 'Add at least one Academic Program in Step 1 before continuing.';
    }
    if (targetStep >= 2) {
      for (final course in _courses) {
        final courseStages = _stages.where((s) => s.courseId == course.id).toList();
        if (courseStages.isEmpty) {
          return 'Program "${course.name}" needs at least one stage in Step 2.';
        }
        if (course.type == 'Integrated' && courseStages.length < 2) {
          return 'Integrated Program "${course.name}" requires at least 2 sequential stages.';
        }
      }
    }
    return null;
  }

  bool isValidLeaderEmail(String email) {
    final clean = email.trim().toLowerCase();
    if (clean.isEmpty) return false;
    final emailRegex = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');
    if (!emailRegex.hasMatch(clean)) return false;
    if (_collegeDomain.isNotEmpty && !clean.endsWith('@${_collegeDomain.toLowerCase()}')) {
      return false;
    }
    return true;
  }

  String? validateAllEnteredLeaderEmails() {
    final activeUnitIds = <String>{
      ..._departments.map((d) => d.id),
      ...directCoordinatorStages.map((s) => s.id),
    };
    for (final unitId in activeUnitIds) {
      final hod = _hods[unitId];
      if (hod != null && hod.email.isNotEmpty && !isValidLeaderEmail(hod.email)) {
        return _collegeDomain.isNotEmpty
            ? 'Email "${hod.email}" must be a valid @$_collegeDomain address.'
            : 'Email "${hod.email}" is not a valid email address.';
      }
    }
    return null;
  }

  bool hasCourseCode(String code, {String? excludeCourseId}) {
    final clean = code.trim().toUpperCase();
    return _courses.any((c) => c.id != excludeCourseId && c.code.toUpperCase() == clean);
  }

  bool hasDepartmentCode(String stageId, String code, {String? excludeDeptId}) {
    final clean = code.trim().toUpperCase();
    return _departments.any((d) => d.stageId == stageId && d.id != excludeDeptId && d.code.toUpperCase() == clean);
  }

  bool hasSectionDuplicate({
    required String stageId,
    required String departmentId,
    required String academicYear,
    required int stageStudyYear,
    required String name,
    required String code,
  }) {
    final cleanName = name.trim().toLowerCase();
    final cleanCode = code.trim().toUpperCase();
    return _sections.any((s) =>
        s.stageId == stageId &&
        s.departmentId == departmentId &&
        s.academicYear == academicYear &&
        s.stageStudyYear == stageStudyYear &&
        (s.name.trim().toLowerCase() == cleanName || s.code.trim().toUpperCase() == cleanCode));
  }

  int computeProgramStudyYear(String courseId, String stageId, int stageStudyYear) {
    final courseStages = _stages.where((s) => s.courseId == courseId).toList();
    courseStages.sort((a, b) => a.sequence.compareTo(b.sequence));
    int offset = 0;
    for (final s in courseStages) {
      if (s.id == stageId) break;
      final digits = s.duration.replaceAll(RegExp(r'[^0-9]'), '');
      final yrs = int.tryParse(digits);
      offset += (yrs != null && yrs > 0) ? yrs : 1;
    }
    return offset + stageStudyYear;
  }

  void setStep(int step) {
    if (step >= 0 && step <= 6) {
      _currentStep = step;
      _errorMessage = null;
      _successMessage = null;
      _safeNotify();
      _saveDraftToFirestore();
    }
  }

  void selectNode(String? nodeId) {
    _selectedNodeId = nodeId;
    _safeNotify();
  }

  void clearMessages() {
    _errorMessage = null;
    _successMessage = null;
    _safeNotify();
  }

  // --- 1. LOAD STRUCTURE / DRAFT (4-TIER RECOVERY) ---
  Future<void> loadDraftOrExistingStructure() async {
    _isLoading = true;
    _errorMessage = null;
    _safeNotify();

    try {
      JsonMap? data;

      // Tier 1: Local SharedPreferences by User UID
      if (userId.isNotEmpty) {
        try {
          final prefs = await SharedPreferences.getInstance();
          final localStr = prefs.getString('hierarchy_draft_user_$userId');
          if (localStr != null && localStr.isNotEmpty) {
            data = jsonDecode(localStr) as JsonMap?;
          }
        } catch (_) {}
      }

      // Tier 2: Local SharedPreferences by Institution ID
      if (data == null) {
        try {
          final prefs = await SharedPreferences.getInstance();
          final localStr = prefs.getString('hierarchy_draft_$institutionId');
          if (localStr != null && localStr.isNotEmpty) {
            data = jsonDecode(localStr) as JsonMap?;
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
          final domain = collegeDoc.data()?['domain'] as String? ??
              collegeDoc.data()?['officialDomain'] as String? ??
              '';
          if (domain.isNotEmpty) {
            _collegeDomain = domain;
          }
        }
      } catch (_) {}

      if (data != null) {
        _currentStep = (data['current_step'] as num?)?.toInt() ?? 0;

        final rawCourses = List<JsonMap>.from(data['courses'] as List? ?? []);
        _courses = rawCourses
            .map((m) => CourseModel.fromMap(m, m['id'] as String? ?? const Uuid().v4()))
            .toList();

        final rawStages = List<JsonMap>.from(data['stages'] as List? ?? []);
        _stages = rawStages
            .map((m) => StageModel.fromMap(m, m['id'] as String? ?? const Uuid().v4()))
            .toList();

        final rawDepts = List<JsonMap>.from(data['departments'] as List? ?? []);
        _departments = rawDepts
            .map((m) => DepartmentModel.fromMap(m, m['id'] as String? ?? const Uuid().v4()))
            .toList();

        final rawSections = List<JsonMap>.from(data['sections'] as List? ?? []);
        _sections = rawSections
            .map((m) => SectionModel.fromMap(m, m['id'] as String? ?? const Uuid().v4()))
            .toList();

        final rawHods = JsonMap.from(data['hods'] as Map? ?? {});
        _hods = rawHods.map(
          (key, value) => MapEntry(key, LocalHodDraft.fromMap(JsonMap.from(value as Map))),
        );
      } else {
        // Otherwise, fetch active collections from Firestore (including stages!)
        _courses = await _repository.getCourses(institutionId);
        _stages = await _repository.getStages(institutionId);
        _departments = await _repository.getDepartments(institutionId);
        _sections = await _repository.getSections(institutionId);

        for (final dept in _departments) {
          _hods[dept.id] = LocalHodDraft(departmentId: dept.id);
        }
        for (final stage in directCoordinatorStages) {
          _hods.putIfAbsent(stage.id, () => LocalHodDraft(departmentId: stage.id));
        }
      }
    } catch (e) {
      _errorMessage = 'Failed to load structure: $e';
    } finally {
      _isLoading = false;
      _isDraftLoaded = true;
      _safeNotify();
    }
  }

  // --- 2. AUTOMATIC NON-BLOCKING BACKGROUND AUTOSAVE ---
  Future<void> _saveDraftToFirestore() async {
    if (!_isDraftLoaded) return;

    try {
      final draftData = <String, dynamic>{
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

  Future<bool> saveDraft() async {
    _isSavingDraft = true;
    _errorMessage = null;
    _safeNotify();
    try {
      await _saveDraftToFirestore();
      _successMessage = 'Draft saved successfully.';
      return true;
    } catch (e) {
      _errorMessage = 'Failed to save draft: $e';
      return false;
    } finally {
      _isSavingDraft = false;
      _safeNotify();
    }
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
      _stages.add(StageModel(
        id: 'stage_${const Uuid().v4().substring(0, 8)}',
        institutionId: institutionId,
        courseId: newCourse.id,
        name: 'Pre-University',
        sequence: 1,
        duration: '2 years',
      ));
      _stages.add(StageModel(
        id: 'stage_${const Uuid().v4().substring(0, 8)}',
        institutionId: institutionId,
        courseId: newCourse.id,
        name: 'Undergraduate',
        sequence: 2,
        duration: '4 years',
      ));
    }

    _selectedNodeId = newCourse.id;
    _safeNotify();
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
      _safeNotify();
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
    _safeNotify();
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
      _safeNotify();
      _saveDraftToFirestore();
    }
  }

  void toggleStageAcademicUnits(String stageId, bool hasUnits) {
    final index = _stages.indexWhere((s) => s.id == stageId);
    if (index != -1) {
      _stages[index] = _stages[index].copyWith(hasAcademicUnits: hasUnits);
      if (!hasUnits) {
        final deptsToRemove = _departments.where((d) => d.stageId == stageId).map((d) => d.id).toList();
        for (final deptId in deptsToRemove) {
          removeDepartment(deptId);
        }
        _hods.putIfAbsent(stageId, () => LocalHodDraft(departmentId: stageId));
      } else {
        _hods.remove(stageId);
      }
      _safeNotify();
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
    for (final deptId in deptsToRemove) {
      removeDepartment(deptId);
    }
    _sections.removeWhere((s) => s.stageId == stageId);
    _hods.remove(stageId);
    _stages.removeWhere((s) => s.id == stageId);
    if (_selectedNodeId == stageId) _selectedNodeId = null;
    _safeNotify();
    _saveDraftToFirestore();
  }

  void removeCourse(String courseId) {
    final stagesToRemove = _stages.where((s) => s.courseId == courseId).map((s) => s.id).toList();
    for (final stageId in stagesToRemove) {
      removeStage(stageId);
    }

    _courses.removeWhere((c) => c.id == courseId);
    if (_selectedNodeId == courseId) _selectedNodeId = null;
    _safeNotify();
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
    String unitType = 'Department',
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
      unitType: unitType,
      description: description.trim(),
    );

    _departments.add(newDept);
    _hods[newDept.id] = LocalHodDraft(departmentId: newDept.id);
    _selectedNodeId = newDept.id;
    _safeNotify();
    _saveDraftToFirestore();
  }

  void updateDepartment(String departmentId, {String? name, String? code, String? unitType, String? description}) {
    final index = _departments.indexWhere((d) => d.id == departmentId);
    if (index != -1) {
      _departments[index] = _departments[index].copyWith(
        name: name,
        code: code?.toUpperCase(),
        unitType: unitType,
        description: description,
      );
      _safeNotify();
      _saveDraftToFirestore();
    }
  }

  void removeDepartment(String departmentId) {
    _sections.removeWhere((s) => s.departmentId == departmentId);
    _hods.remove(departmentId);
    _departments.removeWhere((d) => d.id == departmentId);
    if (_selectedNodeId == departmentId) _selectedNodeId = null;
    _safeNotify();
    _saveDraftToFirestore();
  }

  // --- 5. SECTION ACTIONS ---
  bool addSection({
    required String courseId,
    required String stageId,
    required String departmentId,
    required String name,
    required String code,
    required String academicYear,
    int stageStudyYear = 1,
    int? programStudyYear,
    String semester = '1',
  }) {
    if (name.trim().isEmpty) return false;
    if (hasSectionDuplicate(
      stageId: stageId,
      departmentId: departmentId,
      academicYear: academicYear,
      stageStudyYear: stageStudyYear,
      name: name,
      code: code,
    )) {
      return false;
    }

    final resolvedProgramYear = programStudyYear ??
        computeProgramStudyYear(courseId, stageId, stageStudyYear);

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
      programStudyYear: resolvedProgramYear,
      semester: semester,
    );

    _sections.add(newSec);
    _selectedNodeId = newSec.id;
    _safeNotify();
    _saveDraftToFirestore();
    return true;
  }

  void removeSection(String sectionId) {
    _sections.removeWhere((s) => s.id == sectionId);
    if (_selectedNodeId == sectionId) _selectedNodeId = null;
    _safeNotify();
    _saveDraftToFirestore();
  }

  // --- 6. HOD DETAILS ACTIONS ---
  void updateHodDetails(
    String departmentId, {
    String? fullName,
    String? email,
    String? phoneNumber,
    String? employeeId,
    String? designation,
    String? employmentType,
  }) {
    final hod = _hods.putIfAbsent(departmentId, () => LocalHodDraft(departmentId: departmentId));
    if (fullName != null) hod.fullName = fullName.trim();
    if (email != null) {
      final cleanEmail = email.trim().toLowerCase();
      if (cleanEmail != hod.email) {
        hod.email = cleanEmail;
        // Reset invitation status if email changed so a fresh invite can be dispatched
        hod.invitationId = null;
        hod.invitationStatus = 'not_generated';
      }
    }
    if (phoneNumber != null) hod.phoneNumber = phoneNumber.trim();
    if (employeeId != null) hod.employeeId = employeeId.trim();
    if (designation != null) hod.designation = designation;
    if (employmentType != null) hod.employmentType = employmentType;
    _safeNotify();
    _saveDraftToFirestore();
  }

  String? _loadingUnitId;
  String? get loadingUnitId => _loadingUnitId;

  // --- 7. GENERATE HOD INVITATION LINK VIA BACKEND ---
  Future<void> generateHodInvitation(String unitId) async {
    final hod = _hods[unitId];

    if (hod == null || hod.fullName.isEmpty || hod.email.isEmpty) {
      _errorMessage = 'Please enter full name and official email first.';
      _safeNotify();
      return;
    }
    if (!isValidLeaderEmail(hod.email)) {
      _errorMessage = _collegeDomain.isNotEmpty
          ? 'Email must belong to the official domain @$_collegeDomain.'
          : 'Please enter a valid email address.';
      _safeNotify();
      return;
    }

    _loadingUnitId = unitId;
    _errorMessage = null;
    _successMessage = null;
    _safeNotify();

    try {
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
          departmentId = '';
        } else {
          throw Exception('Academic unit or stage not found.');
        }
      }

      final result = await _repository.inviteHod(
        institutionId: institutionId,
        courseId: courseId,
        departmentId: departmentId,
        fullName: hod.fullName,
        email: hod.email,
        designation: hod.designation,
        employmentType: hod.employmentType,
        stageId: stageId,
      );

      hod.invitationId = result['invitationId'] as String?;
      hod.invitationStatus = 'pending';
      final emailSent = result['emailSent'] as bool? ?? true;

      _saveDraftToFirestore();
      _successMessage = emailSent
          ? 'Invitation generated and email dispatched to ${hod.email}.'
          : 'Invitation saved for ${hod.email}, but email delivery could not be verified.';
    } catch (e) {
      hod.invitationStatus = 'failed';
      _errorMessage = 'Failed to generate invitation: $e';
    } finally {
      _loadingUnitId = null;
      _safeNotify();
    }
  }

  // --- 8. GENERATE BULK HOD INVITATION LINKS FOR A COURSE ---
  Future<void> generateBulkHodInvitations(String courseId) async {
    _loadingUnitId = courseId;
    _errorMessage = null;
    _successMessage = null;
    _safeNotify();

    int successCount = 0;
    int skippedCount = 0;
    int failCount = 0;

    try {
      final courseStages = _stages.where((s) => s.courseId == courseId).toList();

      for (final stage in courseStages) {
        final stageDepts = _departments.where((d) => d.stageId == stage.id).toList();

        // Direct Stage Coordinators
        if (!stage.hasAcademicUnits || stageDepts.isEmpty) {
          final hod = _hods[stage.id];
          if (hod != null && hod.fullName.isNotEmpty && isValidLeaderEmail(hod.email)) {
            if (hod.invitationStatus == 'pending' && (hod.invitationId?.isNotEmpty ?? false)) {
              skippedCount++;
              continue;
            }
            try {
              final result = await _repository.inviteHod(
                institutionId: institutionId,
                courseId: courseId,
                departmentId: '',
                fullName: hod.fullName,
                email: hod.email,
                designation: hod.designation,
                employmentType: hod.employmentType,
                stageId: stage.id,
              );
              hod.invitationId = result['invitationId'] as String?;
              hod.invitationStatus = 'pending';
              successCount++;
            } catch (_) {
              hod.invitationStatus = 'failed';
              failCount++;
            }
          }
        } else {
          // Department HODs
          for (final dept in stageDepts) {
            final hod = _hods[dept.id];
            if (hod != null && hod.fullName.isNotEmpty && isValidLeaderEmail(hod.email)) {
              if (hod.invitationStatus == 'pending' && (hod.invitationId?.isNotEmpty ?? false)) {
                skippedCount++;
                continue;
              }
              try {
                final result = await _repository.inviteHod(
                  institutionId: institutionId,
                  courseId: courseId,
                  departmentId: dept.id,
                  fullName: hod.fullName,
                  email: hod.email,
                  designation: hod.designation,
                  employmentType: hod.employmentType,
                  stageId: dept.stageId,
                );
                hod.invitationId = result['invitationId'] as String?;
                hod.invitationStatus = 'pending';
                successCount++;
              } catch (_) {
                hod.invitationStatus = 'failed';
                failCount++;
              }
            }
          }
        }
      }

      _saveDraftToFirestore();
      if (successCount > 0) {
        final extra = <String>[];
        if (skippedCount > 0) extra.add('$skippedCount already sent');
        if (failCount > 0) extra.add('$failCount failed');
        final suffix = extra.isEmpty ? '' : ' (${extra.join(', ')})';
        _successMessage = 'Successfully generated $successCount invitation(s)$suffix.';
      } else if (failCount > 0) {
        _errorMessage = 'Failed to generate invitations. Please try again.';
      } else if (skippedCount > 0) {
        _successMessage = 'All $skippedCount valid leader(s) for this program already have active invitations.';
      } else {
        _successMessage = 'No new valid coordinators found to invite for this program.';
      }
    } catch (e) {
      _errorMessage = 'Failed to run bulk generation: $e';
    } finally {
      _loadingUnitId = null;
      _safeNotify();
    }
  }

  // --- 9. ATOMIC SAVE COMPLETE CAMPUS STRUCTURE ---
  Future<void> saveFinalCampusStructure() async {
    if (_courses.isEmpty) {
      _errorMessage = 'Hierarchy must contain at least one Academic Program.';
      _safeNotify();
      return;
    }
    if (_stages.isEmpty) {
      _errorMessage = 'Hierarchy must contain at least one Program Stage.';
      _safeNotify();
      return;
    }
    final emailValidationError = validateAllEnteredLeaderEmails();
    if (emailValidationError != null) {
      _errorMessage = emailValidationError;
      _safeNotify();
      return;
    }

    _isLoading = true;
    _errorMessage = null;
    _successMessage = null;
    _safeNotify();

    try {
      final coursesPayload = _courses.map((c) => <String, dynamic>{
            'id': c.id,
            'name': c.name,
            'code': c.code,
            'description': c.description,
            'type': c.type,
          }).toList();

      final stagesPayload = _stages.map((s) => <String, dynamic>{
            'id': s.id,
            'courseId': s.courseId,
            'name': s.name,
            'sequence': s.sequence,
            'duration': s.duration,
            'hasAcademicUnits': s.hasAcademicUnits,
          }).toList();

      final departmentsPayload = _departments.map((d) => <String, dynamic>{
            'id': d.id,
            'courseId': d.courseId,
            'stageId': d.stageId,
            'name': d.name,
            'code': d.code,
            'description': d.description,
            'unitType': d.unitType,
          }).toList();

      final sectionsPayload = _sections.map((sec) => <String, dynamic>{
            'id': sec.id,
            'courseId': sec.courseId,
            'stageId': sec.stageId,
            'departmentId': sec.departmentId,
            'name': sec.name,
            'code': sec.code,
            'academicYear': sec.academicYear,
            'stageStudyYear': sec.stageStudyYear,
            'programStudyYear': sec.programStudyYear,
            'semester': sec.semester,
          }).toList();

      // Build unified leadership payload supporting BOTH Department HODs & Direct Stage Coordinators
      final hodsPayload = <JsonMap>[];

      for (final dept in _departments) {
        final hod = _hods[dept.id];
        if (hod != null && hod.fullName.isNotEmpty && isValidLeaderEmail(hod.email)) {
          hodsPayload.add({
            'localUnitId': dept.id,
            'isStageCoordinator': false,
            'courseId': dept.courseId,
            'stageId': dept.stageId,
            'departmentId': dept.id,
            'fullName': hod.fullName,
            'email': hod.email,
            'designation': hod.designation,
            'employmentType': hod.employmentType,
            'existingInvitationId': hod.invitationId ?? '',
          });
        }
      }

      for (final stage in directCoordinatorStages) {
        final hod = _hods[stage.id];
        if (hod != null && hod.fullName.isNotEmpty && isValidLeaderEmail(hod.email)) {
          hodsPayload.add({
            'localUnitId': stage.id,
            'isStageCoordinator': true,
            'courseId': stage.courseId,
            'stageId': stage.id,
            'departmentId': '',
            'fullName': hod.fullName,
            'email': hod.email,
            'designation': hod.designation,
            'employmentType': hod.employmentType,
            'existingInvitationId': hod.invitationId ?? '',
          });
        }
      }

      // Single atomic server-side Cloud Function call (replaces 40-50 sequential calls)
      await _repository.finalizeCampusHierarchy(
        institutionId: institutionId,
        courses: coursesPayload,
        stages: stagesPayload,
        departments: departmentsPayload,
        sections: sectionsPayload,
        hods: hodsPayload,
      );

      // Clear local & user Firestore drafts (college draft already deleted atomically on server)
      if (userId.isNotEmpty) {
        await _firestore
            .collection('users')
            .doc(userId)
            .collection('drafts')
            .doc('hierarchy_draft')
            .delete()
            .catchError((_) {});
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
      _safeNotify();
    }
  }
}
