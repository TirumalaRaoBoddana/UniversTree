import 'package:cloud_firestore/cloud_firestore.dart';

class AcademicPeriodModel {
  final String id;
  final String institutionId;
  final String name; // e.g. "2026-2027"
  final DateTime startDate;
  final DateTime endDate;
  final String status; // "upcoming" | "active" | "closed" | "archived"
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const AcademicPeriodModel({
    required this.id,
    required this.institutionId,
    required this.name,
    required this.startDate,
    required this.endDate,
    this.status = 'active',
    this.createdAt,
    this.updatedAt,
  });

  factory AcademicPeriodModel.fromMap(Map<String, dynamic> map, String id) {
    return AcademicPeriodModel(
      id: id,
      institutionId: map['institution_id'] as String? ?? map['institutionId'] as String? ?? '',
      name: map['name'] as String? ?? '2026-2027',
      startDate: map['start_date'] != null
          ? (map['start_date'] as Timestamp).toDate()
          : DateTime(2026, 6, 1),
      endDate: map['end_date'] != null
          ? (map['end_date'] as Timestamp).toDate()
          : DateTime(2027, 5, 31),
      status: map['status'] as String? ?? 'active',
      createdAt: map['created_at'] != null
          ? (map['created_at'] as Timestamp).toDate()
          : null,
      updatedAt: map['updated_at'] != null
          ? (map['updated_at'] as Timestamp).toDate()
          : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'institution_id': institutionId,
      'name': name,
      'start_date': Timestamp.fromDate(startDate),
      'end_date': Timestamp.fromDate(endDate),
      'status': status,
      'created_at': createdAt != null ? Timestamp.fromDate(createdAt!) : FieldValue.serverTimestamp(),
      'updated_at': FieldValue.serverTimestamp(),
    };
  }
}
