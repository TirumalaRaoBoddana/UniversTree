import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import '../models/course_model.dart';
import '../models/stage_model.dart';
import '../models/department_model.dart';
import '../models/section_model.dart';
import '../models/faculty_profile_model.dart';
import '../models/subject_model.dart';
import '../models/teaching_assignment_model.dart';

typedef JsonMap = Map<String, dynamic>;
typedef CourseList = List<CourseModel>;
typedef StageList = List<StageModel>;
typedef DepartmentList = List<DepartmentModel>;
typedef SectionList = List<SectionModel>;
typedef FacultyProfileList = List<FacultyProfileModel>;
typedef SubjectList = List<SubjectModel>;
typedef TeachingAssignmentList = List<TeachingAssignmentModel>;

abstract class HierarchyManagementRepository {
  Future<String> createCourse({
    required String institutionId,
    required String name,
    required String code,
    String description = '',
    String type = 'Independent',
  });

  Future<CourseList> getCourses(String institutionId);

  Future<String> createStage({
    required String institutionId,
    required String courseId,
    required String name,
    int sequence = 1,
    String duration = '',
    bool hasAcademicUnits = true,
  });

  Future<StageList> getStages(String institutionId, {String? courseId});

  Future<String> createDepartment({
    required String institutionId,
    required String courseId,
    String stageId = '',
    required String name,
    required String code,
    String description = '',
    String unitType = 'Department',
  });

  Future<DepartmentList> getDepartments(String institutionId, {String? courseId});

  Future<String> createSection({
    required String institutionId,
    required String courseId,
    String stageId = '',
    required String departmentId,
    required String name,
    required String code,
    required String academicYear,
    int stageStudyYear = 1,
    int programStudyYear = 1,
    String semester = '1',
  });

  Future<SectionList> getSections(String institutionId, {String? departmentId});

  Future<JsonMap> inviteHod({
    required String institutionId,
    required String courseId,
    required String departmentId,
    String stageId = '',
    required String fullName,
    required String email,
    required String designation,
    String employmentType = 'full_time',
    List<String> specializations = const [],
  });

  Future<JsonMap> finalizeCampusHierarchy({
    required String institutionId,
    required List<JsonMap> courses,
    required List<JsonMap> stages,
    required List<JsonMap> departments,
    required List<JsonMap> sections,
    required List<JsonMap> hods,
  });

  Future<void> replaceDepartmentHod({
    required String institutionId,
    required String departmentId,
    required String newHodName,
    required String newHodEmail,
    required String newHodDesignation,
  });

  Future<void> inviteFaculty({
    required String institutionId,
    required String courseId,
    required String departmentId,
    required String fullName,
    required String email,
    required String designation,
    String employmentType = 'full_time',
    List<String> specializations = const [],
  });

  Future<FacultyProfileList> getFacultyProfiles(String institutionId, {String? departmentId});

  Future<String> createSubject({
    required String institutionId,
    required String courseId,
    required String departmentId,
    required String name,
    required String code,
    String description = '',
    int credits = 3,
    String semester = '1',
  });

  Future<SubjectList> getSubjects(String institutionId, {String? departmentId});

  Future<String> createTeachingAssignment({
    required String institutionId,
    required String courseId,
    required String departmentId,
    required String facultyId,
    required String subjectId,
    required String sectionId,
    required String academicYear,
    String semester = '1',
  });

  Future<TeachingAssignmentList> getTeachingAssignments(
    String institutionId, {
    String? departmentId,
    String? facultyId,
  });

  Future<void> acceptInstitutionInvitation({
    required String invitationId,
    required String token,
    required String password,
  });

  Future<void> acceptFacultyInvitation({
    required String invitationId,
    required String token,
    required String password,
    String? institutionId,
  });
}

class FirebaseHierarchyManagementRepository implements HierarchyManagementRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseFunctions _functions = FirebaseFunctions.instance;

  @override
  Future<String> createCourse({
    required String institutionId,
    required String name,
    required String code,
    String description = '',
    String type = 'Independent',
  }) async {
    final callable = _functions.httpsCallable('createCourse');
    final result = await callable.call({
      'institutionId': institutionId,
      'name': name,
      'code': code,
      'description': description,
      'type': type,
    });
    return result.data['courseId'] as String;
  }

  @override
  Future<CourseList> getCourses(String institutionId) async {
    final snapshot = await _firestore
        .collection('colleges')
        .doc(institutionId)
        .collection('courses')
        .where('status', isEqualTo: 'active')
        .get();

    return snapshot.docs.map((doc) => CourseModel.fromMap(doc.data(), doc.id)).toList();
  }

  @override
  Future<String> createStage({
    required String institutionId,
    required String courseId,
    required String name,
    int sequence = 1,
    String duration = '',
    bool hasAcademicUnits = true,
  }) async {
    final callable = _functions.httpsCallable('createStage');
    final result = await callable.call({
      'institutionId': institutionId,
      'courseId': courseId,
      'name': name,
      'sequence': sequence,
      'duration': duration,
      'hasAcademicUnits': hasAcademicUnits,
    });
    return result.data['stageId'] as String;
  }

  @override
  Future<StageList> getStages(String institutionId, {String? courseId}) async {
    Query query = _firestore
        .collection('colleges')
        .doc(institutionId)
        .collection('stages')
        .where('status', isEqualTo: 'active');

    if (courseId != null && courseId.isNotEmpty) {
      query = query.where('course_id', isEqualTo: courseId);
    }

    final snapshot = await query.get();
    final stages = snapshot.docs
        .map((doc) => StageModel.fromMap(doc.data() as JsonMap, doc.id))
        .toList();
    stages.sort((a, b) => a.sequence.compareTo(b.sequence));
    return stages;
  }

  @override
  Future<String> createDepartment({
    required String institutionId,
    required String courseId,
    String stageId = '',
    required String name,
    required String code,
    String description = '',
    String unitType = 'Department',
  }) async {
    final callable = _functions.httpsCallable('createDepartment');
    final result = await callable.call({
      'institutionId': institutionId,
      'courseId': courseId,
      'stageId': stageId,
      'name': name,
      'code': code,
      'description': description,
      'unitType': unitType,
    });
    return result.data['departmentId'] as String;
  }

  @override
  Future<DepartmentList> getDepartments(String institutionId, {String? courseId}) async {
    Query query = _firestore
        .collection('colleges')
        .doc(institutionId)
        .collection('departments')
        .where('status', isEqualTo: 'active');

    if (courseId != null && courseId.isNotEmpty) {
      query = query.where('course_id', isEqualTo: courseId);
    }

    final snapshot = await query.get();
    return snapshot.docs
        .map((doc) => DepartmentModel.fromMap(doc.data() as JsonMap, doc.id))
        .toList();
  }

  @override
  Future<String> createSection({
    required String institutionId,
    required String courseId,
    String stageId = '',
    required String departmentId,
    required String name,
    required String code,
    required String academicYear,
    int stageStudyYear = 1,
    int programStudyYear = 1,
    String semester = '1',
  }) async {
    final callable = _functions.httpsCallable('createSection');
    final result = await callable.call({
      'institutionId': institutionId,
      'courseId': courseId,
      'stageId': stageId,
      'departmentId': departmentId,
      'name': name,
      'code': code,
      'academicYear': academicYear,
      'stageStudyYear': stageStudyYear,
      'programStudyYear': programStudyYear,
      'semester': semester,
    });
    return result.data['sectionId'] as String;
  }

  @override
  Future<SectionList> getSections(String institutionId, {String? departmentId}) async {
    Query query = _firestore
        .collection('colleges')
        .doc(institutionId)
        .collection('sections')
        .where('status', isEqualTo: 'active');

    if (departmentId != null && departmentId.isNotEmpty) {
      query = query.where('department_id', isEqualTo: departmentId);
    }

    final snapshot = await query.get();
    return snapshot.docs
        .map((doc) => SectionModel.fromMap(doc.data() as JsonMap, doc.id))
        .toList();
  }

  @override
  Future<JsonMap> inviteHod({
    required String institutionId,
    required String courseId,
    required String departmentId,
    String stageId = '',
    required String fullName,
    required String email,
    required String designation,
    String employmentType = 'full_time',
    List<String> specializations = const [],
  }) async {
    final callable = _functions.httpsCallable('inviteHod');
    final result = await callable.call({
      'institutionId': institutionId,
      'courseId': courseId,
      'departmentId': departmentId,
      'stageId': stageId,
      'fullName': fullName,
      'email': email,
      'designation': designation,
      'employmentType': employmentType,
      'specializations': specializations,
    });
    return JsonMap.from(result.data as Map? ?? {});
  }

  @override
  Future<JsonMap> finalizeCampusHierarchy({
    required String institutionId,
    required List<JsonMap> courses,
    required List<JsonMap> stages,
    required List<JsonMap> departments,
    required List<JsonMap> sections,
    required List<JsonMap> hods,
  }) async {
    final callable = _functions.httpsCallable(
      'finalizeCampusHierarchy',
      options: HttpsCallableOptions(timeout: const Duration(seconds: 60)),
    );
    final result = await callable.call({
      'institutionId': institutionId,
      'courses': courses,
      'stages': stages,
      'departments': departments,
      'sections': sections,
      'hods': hods,
    });
    return JsonMap.from(result.data as Map? ?? {});
  }

  @override
  Future<void> replaceDepartmentHod({
    required String institutionId,
    required String departmentId,
    required String newHodName,
    required String newHodEmail,
    required String newHodDesignation,
  }) async {
    final callable = _functions.httpsCallable('replaceDepartmentHod');
    await callable.call({
      'institutionId': institutionId,
      'departmentId': departmentId,
      'newHodName': newHodName,
      'newHodEmail': newHodEmail,
      'newHodDesignation': newHodDesignation,
    });
  }

  @override
  Future<void> inviteFaculty({
    required String institutionId,
    required String courseId,
    required String departmentId,
    required String fullName,
    required String email,
    required String designation,
    String employmentType = 'full_time',
    List<String> specializations = const [],
  }) async {
    final callable = _functions.httpsCallable('inviteFaculty');
    await callable.call({
      'institutionId': institutionId,
      'courseId': courseId,
      'departmentId': departmentId,
      'fullName': fullName,
      'email': email,
      'designation': designation,
      'employmentType': employmentType,
      'specializations': specializations,
    });
  }

  @override
  Future<FacultyProfileList> getFacultyProfiles(String institutionId, {String? departmentId}) async {
    Query query = _firestore
        .collection('colleges')
        .doc(institutionId)
        .collection('faculty_profiles')
        .where('status', isEqualTo: 'active');

    if (departmentId != null && departmentId.isNotEmpty) {
      query = query.where('department_id', isEqualTo: departmentId);
    }

    final snapshot = await query.get();
    return snapshot.docs
        .map((doc) => FacultyProfileModel.fromMap(doc.data() as JsonMap, doc.id))
        .toList();
  }

  @override
  Future<String> createSubject({
    required String institutionId,
    required String courseId,
    required String departmentId,
    required String name,
    required String code,
    String description = '',
    int credits = 3,
    String semester = '1',
  }) async {
    final callable = _functions.httpsCallable('createSubject');
    final result = await callable.call({
      'institutionId': institutionId,
      'courseId': courseId,
      'departmentId': departmentId,
      'name': name,
      'code': code,
      'description': description,
      'credits': credits,
      'semester': semester,
    });
    return result.data['subjectId'] as String;
  }

  @override
  Future<SubjectList> getSubjects(String institutionId, {String? departmentId}) async {
    Query query = _firestore
        .collection('colleges')
        .doc(institutionId)
        .collection('subjects')
        .where('status', isEqualTo: 'active');

    if (departmentId != null && departmentId.isNotEmpty) {
      query = query.where('department_id', isEqualTo: departmentId);
    }

    final snapshot = await query.get();
    return snapshot.docs
        .map((doc) => SubjectModel.fromMap(doc.data() as JsonMap, doc.id))
        .toList();
  }

  @override
  Future<String> createTeachingAssignment({
    required String institutionId,
    required String courseId,
    required String departmentId,
    required String facultyId,
    required String subjectId,
    required String sectionId,
    required String academicYear,
    String semester = '1',
  }) async {
    final callable = _functions.httpsCallable('createTeachingAssignment');
    final result = await callable.call({
      'institutionId': institutionId,
      'courseId': courseId,
      'departmentId': departmentId,
      'facultyId': facultyId,
      'subjectId': subjectId,
      'sectionId': sectionId,
      'academicYear': academicYear,
      'semester': semester,
    });
    return result.data['assignmentId'] as String;
  }

  @override
  Future<TeachingAssignmentList> getTeachingAssignments(
    String institutionId, {
    String? departmentId,
    String? facultyId,
  }) async {
    Query query = _firestore
        .collection('colleges')
        .doc(institutionId)
        .collection('teaching_assignments')
        .where('status', isEqualTo: 'active');

    if (departmentId != null && departmentId.isNotEmpty) {
      query = query.where('department_id', isEqualTo: departmentId);
    }
    if (facultyId != null && facultyId.isNotEmpty) {
      query = query.where('faculty_id', isEqualTo: facultyId);
    }

    final snapshot = await query.get();
    return snapshot.docs
        .map((doc) => TeachingAssignmentModel.fromMap(doc.data() as JsonMap, doc.id))
        .toList();
  }

  @override
  Future<void> acceptInstitutionInvitation({
    required String invitationId,
    required String token,
    required String password,
  }) async {
    final callable = _functions.httpsCallable('acceptInstitutionInvitation');
    await callable.call({
      'invitationId': invitationId,
      'token': token,
      'password': password,
    });
  }

  @override
  Future<void> acceptFacultyInvitation({
    required String invitationId,
    required String token,
    required String password,
    String? institutionId,
  }) async {
    final callable = _functions.httpsCallable('acceptFacultyInvitation');
    await callable.call({
      'invitationId': invitationId,
      'token': token,
      'password': password,
      if (institutionId != null && institutionId.isNotEmpty)
        'institutionId': institutionId,
    });
  }
}
