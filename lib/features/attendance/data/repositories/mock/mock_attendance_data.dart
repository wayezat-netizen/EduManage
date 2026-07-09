/// Seed data for the Phase-1 in-memory attendance repository. Replaced by real
/// Supabase queries in Phase 2 — nothing here ships to production.
library;

import '../../../../../core/constants/app_constants.dart';
import '../../../domain/entities/class_info.dart';
import '../../../domain/entities/student_attendance.dart';

/// The classes the (mock) teacher is assigned to.
const seedClasses = <ClassInfo>[
  ClassInfo(id: 'cls-6a', name: 'Grade 6 - A', studentCount: 4),
  ClassInfo(id: 'cls-7b', name: 'Grade 7 - B', studentCount: 3),
  ClassInfo(id: 'cls-8a', name: 'Grade 8 - A', studentCount: 3),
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
    };

StudentAttendance _row(String id, String name, String roll) =>
    StudentAttendance(
      studentId: id,
      studentName: name,
      rollNo: roll,
      status: AttendanceStatus.present,
    );
