import 'package:cloud_firestore/cloud_firestore.dart';

enum AcademicGroupType {
  program,    // e.g. "B.Tech CSE"
  grade,      // e.g. "Grade 10"
  batch,      // e.g. "2026 Batch"
  section,    // e.g. "Section A"
  course,     // e.g. "Data Structures"
  other
}

class AcademicGroup {
  final String id;
  final String institutionId;
  final String name;
  final AcademicGroupType type;
  final String? parentGroupId; // e.g. Section A belongs to 2026 Batch
  final String? organizationalUnitId; // Which department does this belong to
  final DateTime? createdAt;
  final bool isArchived;

  const AcademicGroup({
    required this.id,
    required this.institutionId,
    required this.name,
    required this.type,
    this.parentGroupId,
    this.organizationalUnitId,
    this.createdAt,
    this.isArchived = false,
  });

  factory AcademicGroup.fromMap(Map<String, dynamic> map, String id) {
    AcademicGroupType parsedType = AcademicGroupType.other;
    try {
      parsedType = AcademicGroupType.values.firstWhere(
        (e) => e.name == (map['type'] as String?),
        orElse: () => AcademicGroupType.other,
      );
    } catch (_) {}

    return AcademicGroup(
      id: id,
      institutionId: map['institution_id'] as String? ?? '',
      name: map['name'] as String? ?? '',
      type: parsedType,
      parentGroupId: map['parent_group_id'] as String?,
      organizationalUnitId: map['organizational_unit_id'] as String?,
      createdAt: map['created_at'] != null 
        ? (map['created_at'] as Timestamp).toDate() 
        : null,
      isArchived: map['is_archived'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'institution_id': institutionId,
      'name': name,
      'type': type.name,
      'parent_group_id': parentGroupId,
      'organizational_unit_id': organizationalUnitId,
      'created_at': createdAt == null ? FieldValue.serverTimestamp() : Timestamp.fromDate(createdAt!),
      'is_archived': isArchived,
    };
  }

  AcademicGroup copyWith({
    String? name,
    AcademicGroupType? type,
    String? parentGroupId,
    String? organizationalUnitId,
    bool? isArchived,
  }) {
    return AcademicGroup(
      id: id,
      institutionId: institutionId,
      name: name ?? this.name,
      type: type ?? this.type,
      parentGroupId: parentGroupId ?? this.parentGroupId,
      organizationalUnitId: organizationalUnitId ?? this.organizationalUnitId,
      createdAt: createdAt,
      isArchived: isArchived ?? this.isArchived,
    );
  }
}
