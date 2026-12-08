import 'package:cloud_firestore/cloud_firestore.dart';

class StudentEnrollmentModel {
  final String id;
  final String studentId;
  final String institutionId;
  final String courseId;
  final String departmentId;
  final String sectionId;
  final String academicYear;
  final String status; // "active" | "completed" | "transferred"
  final DateTime? createdAt;

  const StudentEnrollmentModel({
    required this.id,
    required this.studentId,
    required this.institutionId,
    required this.courseId,
    required this.departmentId,
    required this.sectionId,
    required this.academicYear,
    this.status = 'active',
    this.createdAt,
  });

  factory StudentEnrollmentModel.fromMap(Map<String, dynamic> map, String id) {
    return StudentEnrollmentModel(
      id: id,
      studentId: map['student_id'] as String? ?? map['studentId'] as String? ?? '',
      institutionId: map['institution_id'] as String? ?? map['institutionId'] as String? ?? '',
      courseId: map['course_id'] as String? ?? map['courseId'] as String? ?? '',
      departmentId: map['department_id'] as String? ?? map['departmentId'] as String? ?? '',
      sectionId: map['section_id'] as String? ?? map['sectionId'] as String? ?? '',
      academicYear: map['academic_year'] as String? ?? map['academicYear'] as String? ?? '',
      status: map['status'] as String? ?? 'active',
      createdAt: map['created_at'] != null ? (map['created_at'] as Timestamp).toDate() : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'student_id': studentId,
      'institution_id': institutionId,
      'course_id': courseId,
      'department_id': departmentId,
      'section_id': sectionId,
      'academic_year': academicYear,
      'status': status,
      'created_at': createdAt != null ? Timestamp.fromDate(createdAt!) : FieldValue.serverTimestamp(),
    };
  }
}
