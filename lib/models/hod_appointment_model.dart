import 'package:cloud_firestore/cloud_firestore.dart';

class HodAppointmentModel {
  final String id;
  final String institutionId;
  final String courseId;
  final String departmentId;
  final String facultyId; // References FacultyProfileModel.userId
  final String status; // "active" | "historical" | "revoked"
  final String appointedByUid;
  final DateTime? appointedAt;
  final DateTime? revokedAt;

  const HodAppointmentModel({
    required this.id,
    required this.institutionId,
    required this.courseId,
    required this.departmentId,
    required this.facultyId,
    this.status = 'active',
    required this.appointedByUid,
    this.appointedAt,
    this.revokedAt,
  });

  factory HodAppointmentModel.fromMap(Map<String, dynamic> map, String id) {
    return HodAppointmentModel(
      id: id,
      institutionId: map['institution_id'] as String? ?? map['institutionId'] as String? ?? '',
      courseId: map['course_id'] as String? ?? map['courseId'] as String? ?? '',
      departmentId: map['department_id'] as String? ?? map['departmentId'] as String? ?? '',
      facultyId: map['faculty_id'] as String? ?? map['facultyId'] as String? ?? '',
      status: map['status'] as String? ?? 'active',
      appointedByUid: map['appointed_by_uid'] as String? ?? map['appointedByUid'] as String? ?? '',
      appointedAt: map['appointed_at'] != null
          ? (map['appointed_at'] as Timestamp).toDate()
          : (map['appointedAt'] != null ? (map['appointedAt'] as Timestamp).toDate() : null),
      revokedAt: map['revoked_at'] != null
          ? (map['revoked_at'] as Timestamp).toDate()
          : (map['revokedAt'] != null ? (map['revokedAt'] as Timestamp).toDate() : null),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'institution_id': institutionId,
      'course_id': courseId,
      'department_id': departmentId,
      'faculty_id': facultyId,
      'status': status,
      'appointed_by_uid': appointedByUid,
      'appointed_at': appointedAt != null ? Timestamp.fromDate(appointedAt!) : FieldValue.serverTimestamp(),
      'revoked_at': revokedAt != null ? Timestamp.fromDate(revokedAt!) : null,
    };
  }
}
