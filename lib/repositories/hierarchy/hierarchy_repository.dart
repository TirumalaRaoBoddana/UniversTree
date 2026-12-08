import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/hierarchy/institution_setup_state.dart';
import '../../models/hierarchy/organizational_unit.dart';
import '../../models/hierarchy/academic_group.dart';

abstract class HierarchyRepository {
  Future<InstitutionSetupState?> getSetupState(String institutionId);
  Future<void> updateSetupState(InstitutionSetupState state);

  Future<List<OrganizationalUnit>> getOrganizationalUnits(String institutionId);
  Future<void> saveOrganizationalUnit(OrganizationalUnit unit);
  Future<void> deleteOrganizationalUnit(String institutionId, String unitId);

  Future<List<AcademicGroup>> getAcademicGroups(String institutionId);
  Future<void> saveAcademicGroup(AcademicGroup group);
  Future<void> deleteAcademicGroup(String institutionId, String groupId);
  
  Future<void> completeSetup(String institutionId);
}

class FirestoreHierarchyRepository implements HierarchyRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  @override
  Future<InstitutionSetupState?> getSetupState(String institutionId) async {
    final doc = await _firestore.collection('colleges').doc(institutionId).collection('config').doc('setup_state').get();
    if (!doc.exists || doc.data() == null) {
      return null;
    }
    return InstitutionSetupState.fromMap(doc.data()!, institutionId);
  }

  @override
  Future<void> updateSetupState(InstitutionSetupState state) async {
    await _firestore
        .collection('colleges')
        .doc(state.institutionId)
        .collection('config')
        .doc('setup_state')
        .set(state.toMap(), SetOptions(merge: true));
  }

  @override
  Future<List<OrganizationalUnit>> getOrganizationalUnits(String institutionId) async {
    final snapshot = await _firestore
        .collection('colleges')
        .doc(institutionId)
        .collection('units')
        .where('is_archived', isEqualTo: false)
        .get();

    return snapshot.docs.map((doc) => OrganizationalUnit.fromMap(doc.data(), doc.id)).toList();
  }

  @override
  Future<void> saveOrganizationalUnit(OrganizationalUnit unit) async {
    final ref = _firestore
        .collection('colleges')
        .doc(unit.institutionId)
        .collection('units')
        .doc(unit.id);
    
    await ref.set(unit.toMap(), SetOptions(merge: true));
  }

  @override
  Future<void> deleteOrganizationalUnit(String institutionId, String unitId) async {
    // Soft delete
    await _firestore
        .collection('colleges')
        .doc(institutionId)
        .collection('units')
        .doc(unitId)
        .update({'is_archived': true});
  }

  @override
  Future<List<AcademicGroup>> getAcademicGroups(String institutionId) async {
    final snapshot = await _firestore
        .collection('colleges')
        .doc(institutionId)
        .collection('academic_groups')
        .where('is_archived', isEqualTo: false)
        .get();

    return snapshot.docs.map((doc) => AcademicGroup.fromMap(doc.data(), doc.id)).toList();
  }

  @override
  Future<void> saveAcademicGroup(AcademicGroup group) async {
    final ref = _firestore
        .collection('colleges')
        .doc(group.institutionId)
        .collection('academic_groups')
        .doc(group.id);
    
    await ref.set(group.toMap(), SetOptions(merge: true));
  }

  @override
  Future<void> deleteAcademicGroup(String institutionId, String groupId) async {
    // Soft delete
    await _firestore
        .collection('colleges')
        .doc(institutionId)
        .collection('academic_groups')
        .doc(groupId)
        .update({'is_archived': true});
  }

  @override
  Future<void> completeSetup(String institutionId) async {
    final batch = _firestore.batch();
    
    // Mark setup as complete
    final setupRef = _firestore.collection('colleges').doc(institutionId).collection('config').doc('setup_state');
    batch.set(setupRef, {
      'is_completed': true,
      'current_step': SetupStep.completed.name,
      'updated_at': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    // Update college document to ACTIVE
    final collegeRef = _firestore.collection('colleges').doc(institutionId);
    batch.set(collegeRef, {
      'setup_completed': true,
      'status': 'ACTIVE',
    }, SetOptions(merge: true));

    await batch.commit();
  }
}
