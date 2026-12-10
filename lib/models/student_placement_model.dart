import 'package:cloud_firestore/cloud_firestore.dart';

class StudentPlacementModel {
  final String id;
  final String studentId;
  final String institutionId;
  final String programId;
  final String stageId;
  final String departmentId; // Optional / empty string if stage-level
  final String sectionId;
  final String academicPeriodId;
  final String admissionCohort; // e.g. "2023 Batch", "2026 Batch"
  final int stageStudyYear; // e.g. Year 1, Year 2 in stage
  final int programStudyYear; // e.g. Year 1 to 6 in program
  final DateTime effectiveFrom;
  final String status; // "active" | "promoted" | "repeating" | "transferred" | "completed"
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const StudentPlacementModel({
    required this.id,
    required this.studentId,
    required this.institutionId,
    required this.programId,
    required this.stageId,
    this.departmentId = '',
    required this.sectionId,
    required this.academicPeriodId,
    required this.admissionCohort,
    this.stageStudyYear = 1,
    this.programStudyYear = 1,
    required this.effectiveFrom,
    this.status = 'active',
    this.createdAt,
    this.updatedAt,
  });

  factory StudentPlacementModel.fromMap(Map<String, dynamic> map, String id) {
    return StudentPlacementModel(
      id: id,
      studentId: map['student_id'] as String? ?? '',
      institutionId: map['institution_id'] as String? ?? '',
      programId: map['program_id'] as String? ?? '',
      stageId: map['stage_id'] as String? ?? '',
      departmentId: map['department_id'] as String? ?? '',
      sectionId: map['section_id'] as String? ?? '',
      academicPeriodId: map['academic_period_id'] as String? ?? '',
      admissionCohort: map['admission_cohort'] as String? ?? '2026 Batch',
      stageStudyYear: (map['stage_study_year'] as num?)?.toInt() ?? 1,
      programStudyYear: (map['program_study_year'] as num?)?.toInt() ?? 1,
      effectiveFrom: map['effective_from'] != null
          ? (map['effective_from'] as Timestamp).toDate()
          : DateTime.now(),
      status: map['status'] as String? ?? 'active',
      createdAt: map['created_at'] != null ? (map['created_at'] as Timestamp).toDate() : null,
      updatedAt: map['updated_at'] != null ? (map['updated_at'] as Timestamp).toDate() : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'student_id': studentId,
      'institution_id': institutionId,
      'program_id': programId,
      'stage_id': stageId,
      'department_id': departmentId,
      'section_id': sectionId,
      'academic_period_id': academicPeriodId,
      'admission_cohort': admissionCohort,
      'stage_study_year': stageStudyYear,
      'program_study_year': programStudyYear,
      'effective_from': Timestamp.fromDate(effectiveFrom),
      'status': status,
      'created_at': createdAt != null ? Timestamp.fromDate(createdAt!) : FieldValue.serverTimestamp(),
      'updated_at': FieldValue.serverTimestamp(),
    };
  }
}
