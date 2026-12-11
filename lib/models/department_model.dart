import 'package:cloud_firestore/cloud_firestore.dart';

class DepartmentModel {
  final String id;
  final String institutionId;
  final String courseId; // Refers to parent Academic Program
  final String stageId; // Refers to parent Stage
  final String name; // e.g. "Computer Science", "Artificial Intelligence"
  final String code; // e.g. "CSE", "AI"
  final String unitType; // "Department" | "Branch" | "Stream" | "Specialization"
  final String description;
  final String? hodFacultyId; // Assigned HOD user/faculty ID
  final String status;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const DepartmentModel({
    required this.id,
    required this.institutionId,
    required this.courseId,
    this.stageId = '',
    required this.name,
    required this.code,
    this.unitType = 'Department',
    this.description = '',
    this.hodFacultyId,
    this.status = 'active',
    this.createdAt,
    this.updatedAt,
  });

  factory DepartmentModel.fromMap(Map<String, dynamic> map, String id) {
    DateTime? parseDate(dynamic val) {
      if (val == null) return null;
      if (val is Timestamp) return val.toDate();
      if (val is String) return DateTime.tryParse(val);
      if (val is int) return DateTime.fromMillisecondsSinceEpoch(val);
      return null;
    }

    return DepartmentModel(
      id: id,
      institutionId: map['institution_id'] as String? ?? map['institutionId'] as String? ?? '',
      courseId: map['course_id'] as String? ?? map['courseId'] as String? ?? '',
      stageId: map['stage_id'] as String? ?? map['stageId'] as String? ?? '',
      name: map['name'] as String? ?? '',
      code: map['code'] as String? ?? '',
      unitType: map['unit_type'] as String? ?? map['unitType'] as String? ?? 'Department',
      description: map['description'] as String? ?? '',
      hodFacultyId: map['hod_faculty_id'] as String? ?? map['hodFacultyId'] as String?,
      status: map['status'] as String? ?? 'active',
      createdAt: parseDate(map['created_at'] ?? map['createdAt']),
      updatedAt: parseDate(map['updated_at'] ?? map['updatedAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'institution_id': institutionId,
      'course_id': courseId,
      'stage_id': stageId,
      'name': name,
      'code': code,
      'unit_type': unitType,
      'description': description,
      'hod_faculty_id': hodFacultyId,
      'status': status,
      'created_at': createdAt != null ? Timestamp.fromDate(createdAt!) : FieldValue.serverTimestamp(),
      'updated_at': FieldValue.serverTimestamp(),
    };
  }

  Map<String, dynamic> toDraftMap() {
    return {
      'id': id,
      'institution_id': institutionId,
      'course_id': courseId,
      'stage_id': stageId,
      'name': name,
      'code': code,
      'unit_type': unitType,
      'description': description,
      'hod_faculty_id': hodFacultyId,
      'status': status,
      'created_at': createdAt?.toIso8601String() ?? DateTime.now().toIso8601String(),
      'updated_at': DateTime.now().toIso8601String(),
    };
  }

  DepartmentModel copyWith({
    String? name,
    String? code,
    String? description,
    String? unitType,
    String? hodFacultyId,
    bool clearHod = false,
    String? status,
  }) {
    return DepartmentModel(
      id: id,
      institutionId: institutionId,
      courseId: courseId,
      stageId: stageId,
      name: name ?? this.name,
      code: code ?? this.code,
      description: description ?? this.description,
      unitType: unitType ?? this.unitType,
      hodFacultyId: clearHod ? null : (hodFacultyId ?? this.hodFacultyId),
      status: status ?? this.status,
      createdAt: createdAt,
      updatedAt: DateTime.now(),
    );
  }
}
