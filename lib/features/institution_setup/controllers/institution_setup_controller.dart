import 'package:flutter/material.dart';
import '../../../models/hierarchy/institution_setup_state.dart';
import '../../../models/hierarchy/organizational_unit.dart';
import '../../../models/hierarchy/academic_group.dart';
import '../../../repositories/hierarchy/hierarchy_repository.dart';
import 'package:uuid/uuid.dart';

class InstitutionSetupController extends ChangeNotifier {
  final HierarchyRepository _repository = FirestoreHierarchyRepository();
  final String institutionId;

  bool _isLoading = true;
  bool get isLoading => _isLoading;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  InstitutionSetupState? _setupState;
  InstitutionSetupState? get setupState => _setupState;

  List<OrganizationalUnit> _units = [];
  List<OrganizationalUnit> get units => _units;

  List<AcademicGroup> _academicGroups = [];
  List<AcademicGroup> get academicGroups => _academicGroups;

  InstitutionSetupController(this.institutionId) {
    _init();
  }

  Future<void> retry() async {
    await _init();
  }

  Future<void> _init() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _setupState = await _repository.getSetupState(institutionId);
      if (_setupState == null) {
        _setupState = InstitutionSetupState(institutionId: institutionId);
        await _repository.updateSetupState(_setupState!);
      }

      _units = await _repository.getOrganizationalUnits(institutionId);
      _academicGroups = await _repository.getAcademicGroups(institutionId);
    } catch (e) {
      _errorMessage = 'Failed to load setup state: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void clearError() {
    if (_errorMessage != null) {
      _errorMessage = null;
      notifyListeners();
    }
  }

  Future<void> nextStep() async {
    if (_setupState == null) return;

    final currentIndex = _setupState!.currentStep.index;
    if (currentIndex < SetupStep.values.length - 1) {
      final nextStep = SetupStep.values[currentIndex + 1];
      _setupState = _setupState!.copyWith(currentStep: nextStep);
      notifyListeners();
      await _repository.updateSetupState(_setupState!);
    }
  }

  Future<void> previousStep() async {
    if (_setupState == null) return;

    final currentIndex = _setupState!.currentStep.index;
    if (currentIndex > 0) {
      final prevStep = SetupStep.values[currentIndex - 1];
      _setupState = _setupState!.copyWith(currentStep: prevStep);
      notifyListeners();
      await _repository.updateSetupState(_setupState!);
    }
  }

  Future<void> setInstitutionType(InstitutionType type) async {
    if (_setupState == null) return;
    
    _setupState = _setupState!.copyWith(type: type);
    notifyListeners();
    await _repository.updateSetupState(_setupState!);
  }

  Future<void> setHasMultipleCampuses(bool value) async {
    if (_setupState == null) return;
    
    _setupState = _setupState!.copyWith(hasMultipleCampuses: value);
    notifyListeners();
    await _repository.updateSetupState(_setupState!);
  }

  // --- Organizational Units ---

  Future<void> addUnit(String name, UnitType type, {String? parentId}) async {
    if (name.trim().isEmpty) {
      _errorMessage = 'Unit name cannot be empty.';
      notifyListeners();
      return;
    }

    try {
      final unit = OrganizationalUnit(
        id: const Uuid().v4(),
        institutionId: institutionId,
        name: name.trim(),
        type: type,
        parentUnitId: parentId,
      );

      _units.add(unit);
      notifyListeners();
      await _repository.saveOrganizationalUnit(unit);
    } catch (e) {
      _errorMessage = 'Failed to add unit: $e';
      notifyListeners();
    }
  }

  Future<void> updateUnit(String id, String newName) async {
    if (newName.trim().isEmpty) return;

    try {
      final index = _units.indexWhere((u) => u.id == id);
      if (index != -1) {
        _units[index] = _units[index].copyWith(name: newName.trim());
        notifyListeners();
        await _repository.saveOrganizationalUnit(_units[index]);
      }
    } catch (e) {
      _errorMessage = 'Failed to update unit: $e';
      notifyListeners();
    }
  }

  Future<void> removeUnit(String id) async {
    try {
      // Basic check: don't allow removing if it has children
      if (_units.any((u) => u.parentUnitId == id)) {
        _errorMessage = 'Cannot remove a unit that contains subunits.';
        notifyListeners();
        return;
      }
      if (_academicGroups.any((g) => g.organizationalUnitId == id)) {
        _errorMessage = 'Cannot remove a unit that contains academic groups.';
        notifyListeners();
        return;
      }

      _units.removeWhere((u) => u.id == id);
      notifyListeners();
      await _repository.deleteOrganizationalUnit(institutionId, id);
    } catch (e) {
      _errorMessage = 'Failed to remove unit: $e';
      notifyListeners();
    }
  }

  // --- Academic Groups ---

  Future<void> addAcademicGroup(String name, AcademicGroupType type, {String? parentId, String? unitId}) async {
    if (name.trim().isEmpty) {
      _errorMessage = 'Group name cannot be empty.';
      notifyListeners();
      return;
    }

    try {
      final group = AcademicGroup(
        id: const Uuid().v4(),
        institutionId: institutionId,
        name: name.trim(),
        type: type,
        parentGroupId: parentId,
        organizationalUnitId: unitId,
      );

      _academicGroups.add(group);
      notifyListeners();
      await _repository.saveAcademicGroup(group);
    } catch (e) {
      _errorMessage = 'Failed to add academic group: $e';
      notifyListeners();
    }
  }

  Future<void> removeAcademicGroup(String id) async {
    try {
      if (_academicGroups.any((g) => g.parentGroupId == id)) {
        _errorMessage = 'Cannot remove a group that contains subgroups.';
        notifyListeners();
        return;
      }

      _academicGroups.removeWhere((g) => g.id == id);
      notifyListeners();
      await _repository.deleteAcademicGroup(institutionId, id);
    } catch (e) {
      _errorMessage = 'Failed to remove group: $e';
      notifyListeners();
    }
  }

  Future<void> completeSetup() async {
    try {
      _isLoading = true;
      notifyListeners();
      
      await _repository.completeSetup(institutionId);
      
      _setupState = _setupState!.copyWith(
        currentStep: SetupStep.completed,
        isCompleted: true,
      );
    } catch (e) {
      _errorMessage = 'Failed to complete setup: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
