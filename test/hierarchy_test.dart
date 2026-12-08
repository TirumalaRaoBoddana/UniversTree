import 'package:flutter_test/flutter_test.dart';
import 'package:universtree/models/course_model.dart';
import 'package:universtree/models/department_model.dart';
import 'package:universtree/models/section_model.dart';
import 'package:universtree/models/faculty_profile_model.dart';
import 'package:universtree/models/hod_appointment_model.dart';

void main() {
  group('Universtree Hierarchy Model Tests', () {
    test('1. CourseModel serialization and copyWith', () {
      final course = CourseModel(
        id: 'c1',
        institutionId: 'ceg_main',
        name: 'Engineering',
        code: 'ENG',
        description: 'School of Engineering',
      );

      final map = course.toMap();
      expect(map['institution_id'], 'ceg_main');
      expect(map['name'], 'Engineering');
      expect(map['code'], 'ENG');

      final copy = course.copyWith(name: 'Faculty of Engineering');
      expect(copy.name, 'Faculty of Engineering');
      expect(copy.code, 'ENG');
    });

    test('2. DepartmentModel belongs to course and tracks HOD', () {
      final dept = DepartmentModel(
        id: 'd1',
        institutionId: 'ceg_main',
        courseId: 'c1',
        name: 'Computer Science',
        code: 'CSE',
        hodFacultyId: 'fac_101',
      );

      final map = dept.toMap();
      expect(map['course_id'], 'c1');
      expect(map['hod_faculty_id'], 'fac_101');

      final unappointed = dept.copyWith(clearHod: true);
      expect(unappointed.hodFacultyId, isNull);
    });

    test('3. SectionModel belongs to department', () {
      final section = SectionModel(
        id: 's1',
        institutionId: 'ceg_main',
        courseId: 'c1',
        departmentId: 'd1',
        name: 'Section A',
        code: 'SEC_A',
        academicYear: '2026-2027',
      );

      expect(section.departmentId, 'd1');
      expect(section.academicYear, '2026-2027');
    });

    test('4. FacultyProfileModel role equality for HOD', () {
      final hodFaculty = FacultyProfileModel(
        userId: 'u_hod_1',
        institutionId: 'ceg_main',
        courseId: 'c1',
        departmentId: 'd1',
        fullName: 'Dr. Jane Doe',
        officialEmail: 'jane.doe@college.edu.in',
        role: 'hod',
        designation: 'Professor',
      );

      expect(hodFaculty.isHod, isTrue);
      expect(hodFaculty.role, 'hod');
    });

    test('5. HodAppointmentModel active status constraint check', () {
      final appointment = HodAppointmentModel(
        id: 'appt_1',
        institutionId: 'ceg_main',
        courseId: 'c1',
        departmentId: 'd1',
        facultyId: 'u_hod_1',
        appointedByUid: 'admin_1',
      );

      expect(appointment.status, 'active');
      expect(appointment.facultyId, 'u_hod_1');
    });
  });
}
