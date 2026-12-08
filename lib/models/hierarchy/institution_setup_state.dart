import 'package:cloud_firestore/cloud_firestore.dart';

enum InstitutionType {
  engineering,
  degree,
  university,
  school,
  juniorCollege,
  polytechnic,
  research,
  other
}

enum SetupStep {
  welcome,
  typeSelection,
  organizationalUnits,
  academicGroups,
  rolesAndAssignments,
  review,
  completed
}

class InstitutionSetupState {
  final String institutionId;
  final InstitutionType type;
  final SetupStep currentStep;
  final bool hasMultipleCampuses;
  final bool isCompleted;
  final DateTime? updatedAt;
  final String? configuredBy;

  const InstitutionSetupState({
    required this.institutionId,
    this.type = InstitutionType.other,
    this.currentStep = SetupStep.welcome,
    this.hasMultipleCampuses = false,
    this.isCompleted = false,
    this.updatedAt,
    this.configuredBy,
  });

  factory InstitutionSetupState.fromMap(Map<String, dynamic> map, String id) {
    InstitutionType parsedType = InstitutionType.other;
    try {
      parsedType = InstitutionType.values.firstWhere(
        (e) => e.name == (map['type'] as String?),
        orElse: () => InstitutionType.other,
      );
    } catch (_) {}

    SetupStep parsedStep = SetupStep.welcome;
    try {
      parsedStep = SetupStep.values.firstWhere(
        (e) => e.name == (map['current_step'] as String?),
        orElse: () => SetupStep.welcome,
      );
    } catch (_) {}

    return InstitutionSetupState(
      institutionId: id,
      type: parsedType,
      currentStep: parsedStep,
      hasMultipleCampuses: map['has_multiple_campuses'] as bool? ?? false,
      isCompleted: map['is_completed'] as bool? ?? false,
      updatedAt: map['updated_at'] != null 
        ? (map['updated_at'] as Timestamp).toDate() 
        : null,
      configuredBy: map['configured_by'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'type': type.name,
      'current_step': currentStep.name,
      'has_multiple_campuses': hasMultipleCampuses,
      'is_completed': isCompleted,
      'updated_at': FieldValue.serverTimestamp(),
      'configured_by': configuredBy,
    };
  }

  InstitutionSetupState copyWith({
    InstitutionType? type,
    SetupStep? currentStep,
    bool? hasMultipleCampuses,
    bool? isCompleted,
    String? configuredBy,
  }) {
    return InstitutionSetupState(
      institutionId: institutionId,
      type: type ?? this.type,
      currentStep: currentStep ?? this.currentStep,
      hasMultipleCampuses: hasMultipleCampuses ?? this.hasMultipleCampuses,
      isCompleted: isCompleted ?? this.isCompleted,
      configuredBy: configuredBy ?? this.configuredBy,
      updatedAt: DateTime.now(),
    );
  }
}
