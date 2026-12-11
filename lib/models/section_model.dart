import 'package:cloud_firestore/cloud_firestore.dart';

class SectionModel {
  final String id;
  final String institutionId;
  final String courseId;
  final String stageId;
  final String departmentId; // Optional / empty string if stage-level section
  final String name; // e.g. "Section A"
  final String code; // e.g. "SEC_A"
  final String academicYear; // e.g. "2026-2027"
  final int stageStudyYear; // e.g. Year 1, Year 2, Year 3, Year 4 in this stage
  final int programStudyYear; // e.g. Overall year 1 to 6 in program
  final String semester; // e.g. "1", "2"
  final int capacity; // e.g. 60
  final String status; // "active" | "inactive"
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const SectionModel({
    required this.id,
    required this.institutionId,
    required this.courseId,
    this.stageId = '',
    this.departmentId = '',
    required this.name,
    required this.code,
    required this.academicYear,
    this.stageStudyYear = 1,
    this.programStudyYear = 1,
    this.semester = '1',
    this.capacity = 60,
    this.status = 'active',
    this.createdAt,
    this.updatedAt,
  });

  factory SectionModel.fromMap(Map<String, dynamic> map, String id) {
    DateTime? parseDate(dynamic val) {
      if (val == null) return null;
      if (val is Timestamp) return val.toDate();
      if (val is String) return DateTime.tryParse(val);
      if (val is int) return DateTime.fromMillisecondsSinceEpoch(val);
      return null;
    }

    return SectionModel(
      id: id,
      institutionId: map['institution_id'] as String? ?? map['institutionId'] as String? ?? '',
      courseId: map['course_id'] as String? ?? map['courseId'] as String? ?? '',
      stageId: map['stage_id'] as String? ?? map['stageId'] as String? ?? '',
      departmentId: map['department_id'] as String? ?? map['departmentId'] as String? ?? '',
      name: map['name'] as String? ?? '',
      code: map['code'] as String? ?? '',
      academicYear: map['academic_year'] as String? ?? map['academicYear'] as String? ?? '2026-2027',
      stageStudyYear: (map['stage_study_year'] as num?)?.toInt() ?? (map['stageStudyYear'] as num?)?.toInt() ?? 1,
      programStudyYear: (map['program_study_year'] as num?)?.toInt() ?? (map['programStudyYear'] as num?)?.toInt() ?? 1,
      semester: map['semester'] as String? ?? '1',
      capacity: (map['capacity'] as num?)?.toInt() ?? 60,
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
      'department_id': departmentId,
      'name': name,
      'code': code,
      'academic_year': academicYear,
      'stage_study_year': stageStudyYear,
      'program_study_year': programStudyYear,
      'semester': semester,
      'capacity': capacity,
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
      'department_id': departmentId,
      'name': name,
      'code': code,
      'academic_year': academicYear,
      'stage_study_year': stageStudyYear,
      'program_study_year': programStudyYear,
      'semester': semester,
      'capacity': capacity,
      'status': status,
      'created_at': createdAt?.toIso8601String() ?? DateTime.now().toIso8601String(),
      'updated_at': DateTime.now().toIso8601String(),
    };
  }

  SectionModel copyWith({
    String? name,
    String? code,
    String? academicYear,
    int? stageStudyYear,
    int? programStudyYear,
    String? semester,
    int? capacity,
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
      stageStudyYear: stageStudyYear ?? this.stageStudyYear,
      programStudyYear: programStudyYear ?? this.programStudyYear,
      semester: semester ?? this.semester,
      capacity: capacity ?? this.capacity,
      status: status ?? this.status,
      createdAt: createdAt,
      updatedAt: DateTime.now(),
    );
  }
}
