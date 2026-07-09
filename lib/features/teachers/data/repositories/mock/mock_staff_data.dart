/// Seed data for the Phase-1 in-memory staff repository. Demonstrates the
/// extensible `post` (not just "Teacher") and the separate admin `privilege`.
library;

import '../../../../../core/constants/app_constants.dart';
import '../../../domain/entities/staff.dart';
import '../../../domain/entities/teacher_assignment.dart';

List<Staff> seedStaff() => [
      Staff(
        id: 'staff-1',
        schoolId: 'demo-school',
        fullName: 'Ahmed Raza',
        post: 'Teacher',
        privilege: StaffPrivilege.none,
        status: StaffStatus.active,
        email: 'ahmed.raza@edumanage.pk',
        phone: '0300-1234567',
        gender: 'Male',
        qualification: 'M.Sc Physics',
        experienceYears: 8,
        joiningDate: DateTime(2019, 3, 1),
      ),
      Staff(
        id: 'staff-2',
        schoolId: 'demo-school',
        fullName: 'Fatima Noor',
        post: 'Coordinator',
        privilege: StaffPrivilege.admin,
        status: StaffStatus.active,
        email: 'fatima.noor@edumanage.pk',
        phone: '0301-7654321',
        gender: 'Female',
        qualification: 'M.A English',
        experienceYears: 12,
        joiningDate: DateTime(2016, 8, 15),
      ),
      Staff(
        id: 'staff-3',
        schoolId: 'demo-school',
        fullName: 'Imran Qureshi',
        post: 'Librarian',
        privilege: StaffPrivilege.none,
        status: StaffStatus.active,
        email: 'imran.q@edumanage.pk',
        phone: '0302-2223334',
        gender: 'Male',
        qualification: 'B.LIS',
        experienceYears: 5,
        joiningDate: DateTime(2021, 1, 10),
      ),
      Staff(
        id: 'staff-4',
        schoolId: 'demo-school',
        fullName: 'Sana Malik',
        post: 'Teacher',
        privilege: StaffPrivilege.none,
        status: StaffStatus.left,
        email: 'sana.malik@edumanage.pk',
        phone: '0303-9998887',
        gender: 'Female',
        qualification: 'B.Ed',
        experienceYears: 3,
        joiningDate: DateTime(2022, 9, 5),
      ),
    ];

List<TeacherAssignment> seedAssignments() => [
      const TeacherAssignment(
        id: 'asg-1',
        staffId: 'staff-1',
        subjectId: 'subj-phy',
        subjectName: 'Physics',
        classId: 'cls-9a',
        className: 'Grade 9 - A',
        curriculumType: CurriculumType.middle,
      ),
      const TeacherAssignment(
        id: 'asg-2',
        staffId: 'staff-1',
        subjectId: 'subj-phy',
        subjectName: 'Physics',
        classId: 'cls-10a',
        className: 'Grade 10 - A',
        curriculumType: CurriculumType.board,
      ),
      const TeacherAssignment(
        id: 'asg-3',
        staffId: 'staff-2',
        subjectId: 'subj-eng',
        subjectName: 'English',
        classId: 'cls-9a',
        className: 'Grade 9 - A',
        curriculumType: CurriculumType.middle,
      ),
    ];
