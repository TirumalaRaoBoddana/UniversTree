import 'package:cloud_firestore/cloud_firestore.dart';

class DepartmentModel {
  final String id;
  final String institutionId;
  final String courseId; // Belongs directly to ONE course
  final String name; // e.g. "Computer Science & Engineering"
  final String code; // e.g. "CSE"
  final String description;
  final String? hodFacultyId; // References active HOD faculty profile ID
  final String status; // "active" | "inactive"
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const DepartmentModel({
    required this.id,
    required this.institutionId,
    required this.courseId,
    required this.name,
    required this.code,
    this.description = '',
    this.hodFacultyId,
    this.status = 'active',
    this.createdAt,
    this.updatedAt,
  });

  factory DepartmentModel.fromMap(Map<String, dynamic> map, String id) {
    return DepartmentModel(
      id: id,
      institutionId: map['institution_id'] as String? ?? map['institutionId'] as String? ?? '',
      courseId: map['course_id'] as String? ?? map['courseId'] as String? ?? '',
      name: map['name'] as String? ?? '',
      code: map['code'] as String? ?? '',
      description: map['description'] as String? ?? '',
      hodFacultyId: map['hod_faculty_id'] as String? ?? map['hodFacultyId'] as String?,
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
      'name': name,
      'code': code,
      'description': description,
      'hod_faculty_id': hodFacultyId,
      'status': status,
      'created_at': createdAt != null ? Timestamp.fromDate(createdAt!) : FieldValue.serverTimestamp(),
      'updated_at': FieldValue.serverTimestamp(),
    };
  }

  DepartmentModel copyWith({
    String? name,
    String? code,
    String? description,
    String? hodFacultyId,
    bool clearHod = false,
    String? status,
  }) {
    return DepartmentModel(
      id: id,
      institutionId: institutionId,
      courseId: courseId,
      name: name ?? this.name,
      code: code ?? this.code,
      description: description ?? this.description,
      hodFacultyId: clearHod ? null : (hodFacultyId ?? this.hodFacultyId),
      status: status ?? this.status,
      createdAt: createdAt,
      updatedAt: DateTime.now(),
    );
  }
}
