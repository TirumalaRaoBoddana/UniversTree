import 'package:cloud_firestore/cloud_firestore.dart';

class TeachingAssignmentModel {
  final String id;
  final String institutionId;
  final String courseId;
  final String departmentId;
  final String facultyId;
  final String subjectId;
  final String sectionId;
  final String academicYear;
  final String semester;
  final String status; // "active" | "completed" | "revoked"
  final DateTime? createdAt;

  const TeachingAssignmentModel({
    required this.id,
    required this.institutionId,
    required this.courseId,
    required this.departmentId,
    required this.facultyId,
    required this.subjectId,
    required this.sectionId,
    required this.academicYear,
    this.semester = '1',
    this.status = 'active',
    this.createdAt,
  });

  factory TeachingAssignmentModel.fromMap(Map<String, dynamic> map, String id) {
    return TeachingAssignmentModel(
      id: id,
      institutionId: map['institution_id'] as String? ?? map['institutionId'] as String? ?? '',
      courseId: map['course_id'] as String? ?? map['courseId'] as String? ?? '',
      departmentId: map['department_id'] as String? ?? map['departmentId'] as String? ?? '',
      facultyId: map['faculty_id'] as String? ?? map['facultyId'] as String? ?? '',
      subjectId: map['subject_id'] as String? ?? map['subjectId'] as String? ?? '',
      sectionId: map['section_id'] as String? ?? map['sectionId'] as String? ?? '',
      academicYear: map['academic_year'] as String? ?? map['academicYear'] as String? ?? '',
      semester: map['semester'] as String? ?? '1',
      status: map['status'] as String? ?? 'active',
      createdAt: map['created_at'] != null ? (map['created_at'] as Timestamp).toDate() : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'institution_id': institutionId,
      'course_id': courseId,
      'department_id': departmentId,
      'faculty_id': facultyId,
      'subject_id': subjectId,
      'section_id': sectionId,
      'academic_year': academicYear,
      'semester': semester,
      'status': status,
      'created_at': createdAt != null ? Timestamp.fromDate(createdAt!) : FieldValue.serverTimestamp(),
    };
  }
}
