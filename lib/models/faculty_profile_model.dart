import 'package:cloud_firestore/cloud_firestore.dart';

class FacultyProfileModel {
  final String userId; // Firebase Auth UID
  final String institutionId;
  final String courseId;
  final String departmentId;
  final String fullName;
  final String officialEmail;
  final String phoneNumber;
  final String employeeId;
  final String role; // "faculty" | "hod"
  final String designation; // "Professor", "Associate Professor", "Assistant Professor", "Lecturer"
  final String employmentType; // "full_time", "part_time", "contract", "visiting"
  final List<String> specializations;
  final String status; // "pending" | "active" | "deactivated"
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const FacultyProfileModel({
    required this.userId,
    required this.institutionId,
    required this.courseId,
    required this.departmentId,
    required this.fullName,
    required this.officialEmail,
    this.phoneNumber = '',
    this.employeeId = '',
    this.role = 'faculty',
    required this.designation,
    this.employmentType = 'full_time',
    this.specializations = const [],
    this.status = 'active',
    this.createdAt,
    this.updatedAt,
  });

  bool get isHod => role == 'hod';

  factory FacultyProfileModel.fromMap(Map<String, dynamic> map, String userId) {
    return FacultyProfileModel(
      userId: userId,
      institutionId: map['institution_id'] as String? ?? map['institutionId'] as String? ?? '',
      courseId: map['course_id'] as String? ?? map['courseId'] as String? ?? '',
      departmentId: map['department_id'] as String? ?? map['departmentId'] as String? ?? '',
      fullName: map['full_name'] as String? ?? map['fullName'] as String? ?? '',
      officialEmail: map['official_email'] as String? ?? map['officialEmail'] as String? ?? '',
      phoneNumber: map['phone_number'] as String? ?? map['phoneNumber'] as String? ?? '',
      employeeId: map['employee_id'] as String? ?? map['employeeId'] as String? ?? '',
      role: map['role'] as String? ?? 'faculty',
      designation: map['designation'] as String? ?? 'Assistant Professor',
      employmentType: map['employment_type'] as String? ?? map['employmentType'] as String? ?? 'full_time',
      specializations: List<String>.from(map['specializations'] as List? ?? []),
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
      'user_id': userId,
      'institution_id': institutionId,
      'course_id': courseId,
      'department_id': departmentId,
      'full_name': fullName,
      'official_email': officialEmail,
      'phone_number': phoneNumber,
      'employee_id': employeeId,
      'role': role,
      'designation': designation,
      'employment_type': employmentType,
      'specializations': specializations,
      'status': status,
      'created_at': createdAt != null ? Timestamp.fromDate(createdAt!) : FieldValue.serverTimestamp(),
      'updated_at': FieldValue.serverTimestamp(),
    };
  }

  FacultyProfileModel copyWith({
    String? fullName,
    String? phoneNumber,
    String? employeeId,
    String? role,
    String? designation,
    String? employmentType,
    List<String>? specializations,
    String? status,
  }) {
    return FacultyProfileModel(
      userId: userId,
      institutionId: institutionId,
      courseId: courseId,
      departmentId: departmentId,
      fullName: fullName ?? this.fullName,
      officialEmail: officialEmail,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      employeeId: employeeId ?? this.employeeId,
      role: role ?? this.role,
      designation: designation ?? this.designation,
      employmentType: employmentType ?? this.employmentType,
      specializations: specializations ?? this.specializations,
      status: status ?? this.status,
      createdAt: createdAt,
      updatedAt: DateTime.now(),
    );
  }
}
