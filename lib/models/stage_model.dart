import 'package:cloud_firestore/cloud_firestore.dart';

class StageModel {
  final String id;
  final String institutionId;
  final String courseId; // Refers to the parent Academic Program
  final String name; // e.g. "Pre-University", "Engineering"
  final int sequence; // e.g. 1, 2
  final String duration; // e.g. "2 years"
  final bool hasAcademicUnits; // Whether this stage contains sub-departments/streams or direct sections
  final String status;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const StageModel({
    required this.id,
    required this.institutionId,
    required this.courseId,
    required this.name,
    this.sequence = 1,
    this.duration = '',
    this.hasAcademicUnits = true,
    this.status = 'active',
    this.createdAt,
    this.updatedAt,
  });

  factory StageModel.fromMap(Map<String, dynamic> map, String id) {
    DateTime? parseDate(dynamic val) {
      if (val == null) return null;
      if (val is Timestamp) return val.toDate();
      if (val is String) return DateTime.tryParse(val);
      if (val is int) return DateTime.fromMillisecondsSinceEpoch(val);
      return null;
    }

    return StageModel(
      id: id,
      institutionId: map['institution_id'] as String? ?? map['institutionId'] as String? ?? '',
      courseId: map['course_id'] as String? ?? map['courseId'] as String? ?? '',
      name: map['name'] as String? ?? '',
      sequence: (map['sequence'] as num?)?.toInt() ?? 1,
      duration: map['duration'] as String? ?? '',
      hasAcademicUnits: map['has_academic_units'] as bool? ?? map['hasAcademicUnits'] as bool? ?? true,
      status: map['status'] as String? ?? 'active',
      createdAt: parseDate(map['created_at'] ?? map['createdAt']),
      updatedAt: parseDate(map['updated_at'] ?? map['updatedAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'institution_id': institutionId,
      'course_id': courseId,
      'name': name,
      'sequence': sequence,
      'duration': duration,
      'has_academic_units': hasAcademicUnits,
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
      'name': name,
      'sequence': sequence,
      'duration': duration,
      'has_academic_units': hasAcademicUnits,
      'status': status,
      'created_at': createdAt?.toIso8601String() ?? DateTime.now().toIso8601String(),
      'updated_at': DateTime.now().toIso8601String(),
    };
  }

  StageModel copyWith({
    String? name,
    int? sequence,
    String? duration,
    bool? hasAcademicUnits,
    String? status,
  }) {
    return StageModel(
      id: id,
      institutionId: institutionId,
      courseId: courseId,
      name: name ?? this.name,
      sequence: sequence ?? this.sequence,
      duration: duration ?? this.duration,
      hasAcademicUnits: hasAcademicUnits ?? this.hasAcademicUnits,
      status: status ?? this.status,
      createdAt: createdAt,
      updatedAt: DateTime.now(),
    );
  }
}
