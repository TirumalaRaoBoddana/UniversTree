import 'package:cloud_firestore/cloud_firestore.dart';

class SubjectModel {
  final String id;
  final String institutionId;
  final String courseId;
  final String departmentId; // Belongs directly to ONE department
  final String name; // e.g. "Data Structures"
  final String code; // e.g. "CS201"
  final String description;
  final int credits;
  final String semester;
  final String status; // "active" | "inactive"
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const SubjectModel({
    required this.id,
    required this.institutionId,
    required this.courseId,
    required this.departmentId,
    required this.name,
    required this.code,
    this.description = '',
    this.credits = 3,
    this.semester = '1',
    this.status = 'active',
    this.createdAt,
    this.updatedAt,
  });

  factory SubjectModel.fromMap(Map<String, dynamic> map, String id) {
    return SubjectModel(
      id: id,
      institutionId: map['institution_id'] as String? ?? map['institutionId'] as String? ?? '',
      courseId: map['course_id'] as String? ?? map['courseId'] as String? ?? '',
      departmentId: map['department_id'] as String? ?? map['departmentId'] as String? ?? '',
      name: map['name'] as String? ?? '',
      code: map['code'] as String? ?? '',
      description: map['description'] as String? ?? '',
      credits: (map['credits'] as num?)?.toInt() ?? 3,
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
      'department_id': departmentId,
      'name': name,
      'code': code,
      'description': description,
      'credits': credits,
      'semester': semester,
      'status': status,
      'created_at': createdAt != null ? Timestamp.fromDate(createdAt!) : FieldValue.serverTimestamp(),
      'updated_at': FieldValue.serverTimestamp(),
    };
  }
}
