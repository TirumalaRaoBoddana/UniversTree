import 'package:cloud_firestore/cloud_firestore.dart';

class FacultyInvitationModel {
  final String id;
  final String institutionId;
  final String courseId;
  final String departmentId;
  final String fullName;
  final String email;
  final String designation;
  final String employmentType;
  final String role; // "faculty" | "hod"
  final String hashedToken;
  final String status; // "pending" | "consumed" | "expired" | "revoked"
  final String invitedByUid;
  final DateTime? createdAt;
  final DateTime? expiresAt;
  final DateTime? consumedAt;

  const FacultyInvitationModel({
    required this.id,
    required this.institutionId,
    required this.courseId,
    required this.departmentId,
    required this.fullName,
    required this.email,
    required this.designation,
    this.employmentType = 'full_time',
    this.role = 'faculty',
    required this.hashedToken,
    this.status = 'pending',
    required this.invitedByUid,
    this.createdAt,
    this.expiresAt,
    this.consumedAt,
  });

  bool get isExpired => expiresAt != null && DateTime.now().isAfter(expiresAt!);
  bool get isValid => status == 'pending' && !isExpired;

  factory FacultyInvitationModel.fromMap(Map<String, dynamic> map, String id) {
    return FacultyInvitationModel(
      id: id,
      institutionId: map['institution_id'] as String? ?? map['institutionId'] as String? ?? '',
      courseId: map['course_id'] as String? ?? map['courseId'] as String? ?? '',
      departmentId: map['department_id'] as String? ?? map['departmentId'] as String? ?? '',
      fullName: map['full_name'] as String? ?? map['fullName'] as String? ?? '',
      email: map['email'] as String? ?? '',
      designation: map['designation'] as String? ?? 'Assistant Professor',
      employmentType: map['employment_type'] as String? ?? map['employmentType'] as String? ?? 'full_time',
      role: map['role'] as String? ?? 'faculty',
      hashedToken: map['hashed_token'] as String? ?? map['hashedToken'] as String? ?? '',
      status: map['status'] as String? ?? 'pending',
      invitedByUid: map['invited_by_uid'] as String? ?? map['invitedByUid'] as String? ?? '',
      createdAt: map['created_at'] != null ? (map['created_at'] as Timestamp).toDate() : null,
      expiresAt: map['expires_at'] != null ? (map['expires_at'] as Timestamp).toDate() : null,
      consumedAt: map['consumed_at'] != null ? (map['consumed_at'] as Timestamp).toDate() : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'institution_id': institutionId,
      'course_id': courseId,
      'department_id': departmentId,
      'full_name': fullName,
      'email': email,
      'designation': designation,
      'employment_type': employmentType,
      'role': role,
      'hashed_token': hashedToken,
      'status': status,
      'invited_by_uid': invitedByUid,
      'created_at': createdAt != null ? Timestamp.fromDate(createdAt!) : FieldValue.serverTimestamp(),
      'expires_at': expiresAt != null ? Timestamp.fromDate(expiresAt!) : null,
      'consumed_at': consumedAt != null ? Timestamp.fromDate(consumedAt!) : null,
    };
  }
}
