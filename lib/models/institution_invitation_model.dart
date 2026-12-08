import 'package:cloud_firestore/cloud_firestore.dart';

class InstitutionInvitationModel {
  final String id; // Secure invitation ID
  final String institutionId;
  final String email;
  final String role; // "college_admin"
  final String hashedToken;
  final String status; // "pending" | "consumed" | "expired" | "revoked"
  final DateTime? createdAt;
  final DateTime? expiresAt;
  final DateTime? consumedAt;

  const InstitutionInvitationModel({
    required this.id,
    required this.institutionId,
    required this.email,
    this.role = 'college_admin',
    required this.hashedToken,
    this.status = 'pending',
    this.createdAt,
    this.expiresAt,
    this.consumedAt,
  });

  bool get isExpired => expiresAt != null && DateTime.now().isAfter(expiresAt!);
  bool get isValid => status == 'pending' && !isExpired;

  factory InstitutionInvitationModel.fromMap(Map<String, dynamic> map, String id) {
    return InstitutionInvitationModel(
      id: id,
      institutionId: map['institution_id'] as String? ?? map['institutionId'] as String? ?? '',
      email: map['email'] as String? ?? '',
      role: map['role'] as String? ?? 'college_admin',
      hashedToken: map['hashed_token'] as String? ?? map['hashedToken'] as String? ?? '',
      status: map['status'] as String? ?? 'pending',
      createdAt: map['created_at'] != null ? (map['created_at'] as Timestamp).toDate() : null,
      expiresAt: map['expires_at'] != null ? (map['expires_at'] as Timestamp).toDate() : null,
      consumedAt: map['consumed_at'] != null ? (map['consumed_at'] as Timestamp).toDate() : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'institution_id': institutionId,
      'email': email,
      'role': role,
      'hashed_token': hashedToken,
      'status': status,
      'created_at': createdAt != null ? Timestamp.fromDate(createdAt!) : FieldValue.serverTimestamp(),
      'expires_at': expiresAt != null ? Timestamp.fromDate(expiresAt!) : null,
      'consumed_at': consumedAt != null ? Timestamp.fromDate(consumedAt!) : null,
    };
  }
}
