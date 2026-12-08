import 'package:cloud_firestore/cloud_firestore.dart';

enum UnitType {
  campus,
  school, // e.g. "School of Engineering"
  faculty, // e.g. "Faculty of Science"
  department,
  division,
  researchCentre,
  other
}

class OrganizationalUnit {
  final String id;
  final String institutionId;
  final String name;
  final UnitType type;
  final String? parentUnitId; // null if top-level
  final DateTime? createdAt;
  final bool isArchived;

  const OrganizationalUnit({
    required this.id,
    required this.institutionId,
    required this.name,
    required this.type,
    this.parentUnitId,
    this.createdAt,
    this.isArchived = false,
  });

  factory OrganizationalUnit.fromMap(Map<String, dynamic> map, String id) {
    UnitType parsedType = UnitType.other;
    try {
      parsedType = UnitType.values.firstWhere(
        (e) => e.name == (map['type'] as String?),
        orElse: () => UnitType.other,
      );
    } catch (_) {}

    return OrganizationalUnit(
      id: id,
      institutionId: map['institution_id'] as String? ?? '',
      name: map['name'] as String? ?? '',
      type: parsedType,
      parentUnitId: map['parent_unit_id'] as String?,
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
      'parent_unit_id': parentUnitId,
      'created_at': createdAt == null ? FieldValue.serverTimestamp() : Timestamp.fromDate(createdAt!),
      'is_archived': isArchived,
    };
  }

  OrganizationalUnit copyWith({
    String? name,
    UnitType? type,
    String? parentUnitId,
    bool? isArchived,
  }) {
    return OrganizationalUnit(
      id: id,
      institutionId: institutionId,
      name: name ?? this.name,
      type: type ?? this.type,
      parentUnitId: parentUnitId ?? this.parentUnitId,
      createdAt: createdAt,
      isArchived: isArchived ?? this.isArchived,
    );
  }
}
