import 'package:cloud_firestore/cloud_firestore.dart';

class CourseModel {
  final String id;
  final String institutionId;
  final String name; // e.g. "Engineering", "Arts & Science", "Pre-University"
  final String code; // e.g. "ENG", "ARTS", "PUC"
  final String type; // "Independent" | "Integrated"
  final String description;
  final String status; // "active" | "inactive"
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const CourseModel({
    required this.id,
    required this.institutionId,
    required this.name,
    required this.code,
    this.description = '',
    this.type = 'Independent',
    this.status = 'active',
    this.createdAt,
    this.updatedAt,
  });

  factory CourseModel.fromMap(Map<String, dynamic> map, String id) {
    DateTime? parseDate(dynamic val) {
      if (val == null) return null;
      if (val is Timestamp) return val.toDate();
      if (val is String) return DateTime.tryParse(val);
      if (val is int) return DateTime.fromMillisecondsSinceEpoch(val);
      return null;
    }

    return CourseModel(
      id: id,
      institutionId: map['institution_id'] as String? ?? map['institutionId'] as String? ?? '',
      name: map['name'] as String? ?? '',
      code: map['code'] as String? ?? '',
      description: map['description'] as String? ?? '',
      type: map['type'] as String? ?? 'Independent',
      status: map['status'] as String? ?? 'active',
      createdAt: parseDate(map['created_at'] ?? map['createdAt']),
      updatedAt: parseDate(map['updated_at'] ?? map['updatedAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'institution_id': institutionId,
      'name': name,
      'code': code,
      'description': description,
      'type': type,
      'status': status,
      'created_at': createdAt != null ? Timestamp.fromDate(createdAt!) : FieldValue.serverTimestamp(),
      'updated_at': FieldValue.serverTimestamp(),
    };
  }

  Map<String, dynamic> toDraftMap() {
    return {
      'id': id,
      'institution_id': institutionId,
      'name': name,
      'code': code,
      'description': description,
      'type': type,
      'status': status,
      'created_at': createdAt?.toIso8601String() ?? DateTime.now().toIso8601String(),
      'updated_at': DateTime.now().toIso8601String(),
    };
  }

  CourseModel copyWith({
    String? name,
    String? code,
    String? description,
    String? type,
    String? status,
  }) {
    return CourseModel(
      id: id,
      institutionId: institutionId,
      name: name ?? this.name,
      code: code ?? this.code,
      description: description ?? this.description,
      type: type ?? this.type,
      status: status ?? this.status,
      createdAt: createdAt,
      updatedAt: DateTime.now(),
    );
  }
}
