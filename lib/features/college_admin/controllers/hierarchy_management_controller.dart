import 'package:flutter/material.dart';
import '../../../models/course_model.dart';
import '../../../models/department_model.dart';
import '../../../models/section_model.dart';
import '../../../models/faculty_profile_model.dart';
import '../../../models/subject_model.dart';
import '../../../models/teaching_assignment_model.dart';
import '../../../repositories/hierarchy_management_repository.dart';

class HierarchyManagementController extends ChangeNotifier {
  final HierarchyManagementRepository _repository = FirebaseHierarchyManagementRepository();
  final String institutionId;

  bool _isLoading = true;
  bool get isLoading => _isLoading;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  List<CourseModel> _courses = [];
  List<CourseModel> get courses => _courses;

  List<DepartmentModel> _departments = [];
  List<DepartmentModel> get departments => _departments;

  List<SectionModel> _sections = [];
  List<SectionModel> get sections => _sections;

  List<FacultyProfileModel> _facultyProfiles = [];
  List<FacultyProfileModel> get facultyProfiles => _facultyProfiles;

  List<SubjectModel> _subjects = [];
  List<SubjectModel> get subjects => _subjects;

  List<TeachingAssignmentModel> _teachingAssignments = [];
  List<TeachingAssignmentModel> get teachingAssignments => _teachingAssignments;

  HierarchyManagementController(this.institutionId) {
    loadHierarchy();
  }

  Future<void> loadHierarchy() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _courses = await _repository.getCourses(institutionId);
      _departments = await _repository.getDepartments(institutionId);
      _sections = await _repository.getSections(institutionId);
      _facultyProfiles = await _repository.getFacultyProfiles(institutionId);
      _subjects = await _repository.getSubjects(institutionId);
      _teachingAssignments = await _repository.getTeachingAssignments(institutionId);
    } catch (e) {
      _errorMessage = 'Failed to load institution hierarchy: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void clearError() {
    if (_errorMessage != null) {
      _errorMessage = null;
      notifyListeners();
    }
  }

  Future<void> addCourse({required String name, required String code, String description = ''}) async {
    try {
      _isLoading = true;
      notifyListeners();
      await _repository.createCourse(
        institutionId: institutionId,
        name: name,
        code: code,
        description: description,
      );
      await loadHierarchy();
    } catch (e) {
      _errorMessage = 'Failed to create course: $e';
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> addDepartment({
    required String courseId,
    required String name,
    required String code,
    String description = '',
  }) async {
    try {
      _isLoading = true;
      notifyListeners();
      await _repository.createDepartment(
        institutionId: institutionId,
        courseId: courseId,
        name: name,
        code: code,
        description: description,
      );
      await loadHierarchy();
    } catch (e) {
      _errorMessage = 'Failed to create department: $e';
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> addSection({
    required String courseId,
    required String departmentId,
    required String name,
    required String code,
    required String academicYear,
    String semester = '1',
  }) async {
    try {
      _isLoading = true;
      notifyListeners();
      await _repository.createSection(
        institutionId: institutionId,
        courseId: courseId,
        departmentId: departmentId,
        name: name,
        code: code,
        academicYear: academicYear,
        semester: semester,
      );
      await loadHierarchy();
    } catch (e) {
      _errorMessage = 'Failed to create section: $e';
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> inviteHod({
    required String courseId,
    required String departmentId,
    required String fullName,
    required String email,
    required String designation,
    String employmentType = 'full_time',
  }) async {
    try {
      _isLoading = true;
      notifyListeners();
      await _repository.inviteHod(
        institutionId: institutionId,
        courseId: courseId,
        departmentId: departmentId,
        fullName: fullName,
        email: email,
        designation: designation,
        employmentType: employmentType,
      );
      await loadHierarchy();
    } catch (e) {
      _errorMessage = 'Failed to invite HOD: $e';
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> replaceDepartmentHod({
    required String departmentId,
    required String newHodName,
    required String newHodEmail,
    required String newHodDesignation,
  }) async {
    try {
      _isLoading = true;
      notifyListeners();
      await _repository.replaceDepartmentHod(
        institutionId: institutionId,
        departmentId: departmentId,
        newHodName: newHodName,
        newHodEmail: newHodEmail,
        newHodDesignation: newHodDesignation,
      );
      await loadHierarchy();
    } catch (e) {
      _errorMessage = 'Failed to replace HOD: $e';
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> inviteFaculty({
    required String courseId,
    required String departmentId,
    required String fullName,
    required String email,
    required String designation,
    String employmentType = 'full_time',
  }) async {
    try {
      _isLoading = true;
      notifyListeners();
      await _repository.inviteFaculty(
        institutionId: institutionId,
        courseId: courseId,
        departmentId: departmentId,
        fullName: fullName,
        email: email,
        designation: designation,
        employmentType: employmentType,
      );
      await loadHierarchy();
    } catch (e) {
      _errorMessage = 'Failed to invite faculty: $e';
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> addSubject({
    required String courseId,
    required String departmentId,
    required String name,
    required String code,
    String description = '',
    int credits = 3,
    String semester = '1',
  }) async {
    try {
      _isLoading = true;
      notifyListeners();
      await _repository.createSubject(
        institutionId: institutionId,
        courseId: courseId,
        departmentId: departmentId,
        name: name,
        code: code,
        description: description,
        credits: credits,
        semester: semester,
      );
      await loadHierarchy();
    } catch (e) {
      _errorMessage = 'Failed to create subject: $e';
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> assignTeaching({
    required String courseId,
    required String departmentId,
    required String facultyId,
    required String subjectId,
    required String sectionId,
    required String academicYear,
    String semester = '1',
  }) async {
    try {
      _isLoading = true;
      notifyListeners();
      await _repository.createTeachingAssignment(
        institutionId: institutionId,
        courseId: courseId,
        departmentId: departmentId,
        facultyId: facultyId,
        subjectId: subjectId,
        sectionId: sectionId,
        academicYear: academicYear,
        semester: semester,
      );
      await loadHierarchy();
    } catch (e) {
      _errorMessage = 'Failed to create teaching assignment: $e';
      _isLoading = false;
      notifyListeners();
    }
  }
}
