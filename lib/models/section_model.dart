import 'package:cloud_firestore/cloud_firestore.dart';

class SectionModel {
  final String id;
  final String institutionId;
  final String courseId;
  final String stageId;
  final String departmentId; // Belongs directly to ONE department
  final String name; // e.g. "Section A"
  final String code; // e.g. "SEC_A"
  final String academicYear; // e.g. "2026-2027" or "1st Year"
  final String semester; // e.g. "1", "2", "3"
  final String status; // "active" | "inactive"
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const SectionModel({
    required this.id,
    required this.institutionId,
    required this.courseId,
    this.stageId = '',
    required this.departmentId,
    required this.name,
    required this.code,
    required this.academicYear,
    this.semester = '1',
    this.status = 'active',
    this.createdAt,
    this.updatedAt,
  });

  factory SectionModel.fromMap(Map<String, dynamic> map, String id) {
    return SectionModel(
      id: id,
      institutionId: map['institution_id'] as String? ?? map['institutionId'] as String? ?? '',
      courseId: map['course_id'] as String? ?? map['courseId'] as String? ?? '',
      stageId: map['stage_id'] as String? ?? map['stageId'] as String? ?? '',
      departmentId: map['department_id'] as String? ?? map['departmentId'] as String? ?? '',
      name: map['name'] as String? ?? '',
      code: map['code'] as String? ?? '',
      academicYear: map['academic_year'] as String? ?? map['academicYear'] as String? ?? '2026-2027',
      semester: map['semester'] as String? ?? '1',
      status: map['status'] as String? ?? 'active',
      createdAt: map['created_at'] != null
          ? (map['created_at'] as Timestamp).toDate()
          : (map['createdAt'] != null ? (map['createdAt'] as Timestamp).toDate() : null),
      updatedAt: map['updated_at'] != null
          ? (map['updated_at'] as Timestamp).toDate()
          : (map['updatedAt'] != null ? (map['updatedAt'] as Timestamp).toDate() : null),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'institution_id': institutionId,
      'course_id': courseId,
      'stage_id': stageId,
      'department_id': departmentId,
      'name': name,
      'code': code,
      'academic_year': academicYear,
      'semester': semester,
      'status': status,
      'created_at': createdAt != null ? Timestamp.fromDate(createdAt!) : FieldValue.serverTimestamp(),
      'updated_at': FieldValue.serverTimestamp(),
    };
  }

  SectionModel copyWith({
    String? name,
    String? code,
    String? academicYear,
    String? semester,
    String? status,
  }) {
    return SectionModel(
      id: id,
      institutionId: institutionId,
      courseId: courseId,
      stageId: stageId,
      departmentId: departmentId,
      name: name ?? this.name,
      code: code ?? this.code,
      academicYear: academicYear ?? this.academicYear,
      semester: semester ?? this.semester,
      status: status ?? this.status,
      createdAt: createdAt,
      updatedAt: DateTime.now(),
    );
  }
}
