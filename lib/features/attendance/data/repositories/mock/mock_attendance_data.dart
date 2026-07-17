/// Seed data for the Phase-1 in-memory attendance repository. Replaced by real
/// Supabase queries in Phase 2 — nothing here ships to production.
library;

import '../../../../../core/constants/app_constants.dart';
import '../../../domain/entities/class_info.dart';
import '../../../domain/entities/student_attendance.dart';

/// The school's classes — the canonical Phase-1 roster shared by Attendance,
/// Dashboard, Finance, and Examination. Each class carries a `curriculumType`
/// (audit Part A.4: the four separate exam systems) so all four Examination
/// sections have real classes: Junior + Middle (school grades), Board (SSC),
/// Cambridge (O/A-Level).
const seedClasses = <ClassInfo>[
  ClassInfo(
    id: 'cls-6a',
    name: 'Grade 6 - A',
    studentCount: 4,
    curriculumType: CurriculumType.junior,
  ),
  ClassInfo(
    id: 'cls-7b',
    name: 'Grade 7 - B',
    studentCount: 3,
    curriculumType: CurriculumType.junior,
  ),
  ClassInfo(
    id: 'cls-8a',
    name: 'Grade 8 - A',
    studentCount: 3,
    curriculumType: CurriculumType.middle,
  ),
  ClassInfo(
    id: 'cls-ssc9',
    name: 'SSC - IX',
    studentCount: 2,
    curriculumType: CurriculumType.board,
  ),
  ClassInfo(
    id: 'cls-ssc10',
    name: 'SSC - X',
    studentCount: 2,
    curriculumType: CurriculumType.board,
  ),
  ClassInfo(
    id: 'cls-ol',
    name: 'O Level - A',
    studentCount: 2,
    curriculumType: CurriculumType.cambridge,
  ),
  ClassInfo(
    id: 'cls-al',
    name: 'A Level - A',
    studentCount: 2,
    curriculumType: CurriculumType.cambridge,
  ),
];

/// Default roster (all present) per class id. The repository copies these so
/// edits + saves don't mutate the seed.
Map<String, List<StudentAttendance>> seedRosters() => {
  'cls-6a': [
    _row('std-01', 'Ayaan Khan', '6A-01'),
    _row('std-02', 'Fatima Noor', '6A-02'),
    _row('std-07', 'Hania Malik', '6A-03'),
    _row('std-08', 'Usman Tariq', '6A-04'),
  ],
  'cls-7b': [
    _row('std-03', 'Hassan Raza', '7B-01'),
    _row('std-04', 'Zainab Ali', '7B-02'),
    _row('std-09', 'Areeba Javed', '7B-03'),
  ],
  'cls-8a': [
    _row('std-05', 'Bilal Ahmed', '8A-01'),
    _row('std-06', 'Ibrahim Sheikh', '8A-02'),
    _row('std-10', 'Maryam Iqbal', '8A-03'),
  ],
  'cls-ssc9': [
    _row('std-11', 'Ali Raza', '9-01'),
    _row('std-12', 'Sana Tariq', '9-02'),
  ],
  'cls-ssc10': [
    _row('std-13', 'Hamza Sheikh', '10-01'),
    _row('std-14', 'Iqra Nadeem', '10-02'),
  ],
  'cls-ol': [
    _row('std-15', 'Zoya Khan', 'OL-01'),
    _row('std-16', 'Danish Ali', 'OL-02'),
  ],
  'cls-al': [
    _row('std-17', 'Emaan Fatima', 'AL-01'),
    _row('std-18', 'Rehan Malik', 'AL-02'),
  ],
};

StudentAttendance _row(String id, String name, String roll) =>
    StudentAttendance(
      studentId: id,
      studentName: name,
      rollNo: roll,
      status: AttendanceStatus.present,
    );
