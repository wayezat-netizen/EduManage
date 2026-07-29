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
  // Class 1
  ClassInfo(id: 'class-1a', name: 'Class 1 - A', studentCount: 7, curriculumType: CurriculumType.junior),
  ClassInfo(id: 'class-1b', name: 'Class 1 - B', studentCount: 4, curriculumType: CurriculumType.junior),
  ClassInfo(id: 'class-1c', name: 'Class 1 - C', studentCount: 4, curriculumType: CurriculumType.junior),
  ClassInfo(id: 'class-1d', name: 'Class 1 - D', studentCount: 4, curriculumType: CurriculumType.junior),
  // Class 2
  ClassInfo(id: 'class-2a', name: 'Class 2 - A', studentCount: 4, curriculumType: CurriculumType.junior),
  ClassInfo(id: 'class-2b', name: 'Class 2 - B', studentCount: 4, curriculumType: CurriculumType.junior),
  ClassInfo(id: 'class-2c', name: 'Class 2 - C', studentCount: 4, curriculumType: CurriculumType.junior),
  ClassInfo(id: 'class-2d', name: 'Class 2 - D', studentCount: 4, curriculumType: CurriculumType.junior),
  // Class 3
  ClassInfo(id: 'class-3a', name: 'Class 3 - A', studentCount: 4, curriculumType: CurriculumType.junior),
  ClassInfo(id: 'class-3b', name: 'Class 3 - B', studentCount: 4, curriculumType: CurriculumType.junior),
  ClassInfo(id: 'class-3c', name: 'Class 3 - C', studentCount: 4, curriculumType: CurriculumType.junior),
  ClassInfo(id: 'class-3d', name: 'Class 3 - D', studentCount: 4, curriculumType: CurriculumType.junior),
  // Class 4
  ClassInfo(id: 'class-4a', name: 'Class 4 - A', studentCount: 4, curriculumType: CurriculumType.junior),
  ClassInfo(id: 'class-4b', name: 'Class 4 - B', studentCount: 4, curriculumType: CurriculumType.junior),
  ClassInfo(id: 'class-4c', name: 'Class 4 - C', studentCount: 4, curriculumType: CurriculumType.junior),
  ClassInfo(id: 'class-4d', name: 'Class 4 - D', studentCount: 4, curriculumType: CurriculumType.junior),
  // Class 5
  ClassInfo(id: 'class-5a', name: 'Class 5 - A', studentCount: 4, curriculumType: CurriculumType.junior),
  ClassInfo(id: 'class-5b', name: 'Class 5 - B', studentCount: 4, curriculumType: CurriculumType.junior),
  ClassInfo(id: 'class-5c', name: 'Class 5 - C', studentCount: 4, curriculumType: CurriculumType.junior),
  ClassInfo(id: 'class-5d', name: 'Class 5 - D', studentCount: 4, curriculumType: CurriculumType.junior),
  // Class 6
  ClassInfo(id: 'class-6a', name: 'Class 6 - A', studentCount: 4, curriculumType: CurriculumType.middle),
  ClassInfo(id: 'class-6b', name: 'Class 6 - B', studentCount: 4, curriculumType: CurriculumType.middle),
  ClassInfo(id: 'class-6c', name: 'Class 6 - C', studentCount: 4, curriculumType: CurriculumType.middle),
  ClassInfo(id: 'class-6d', name: 'Class 6 - D', studentCount: 4, curriculumType: CurriculumType.middle),
  // Class 7
  ClassInfo(id: 'class-7a', name: 'Class 7 - A', studentCount: 4, curriculumType: CurriculumType.middle),
  ClassInfo(id: 'class-7b', name: 'Class 7 - B', studentCount: 4, curriculumType: CurriculumType.middle),
  ClassInfo(id: 'class-7c', name: 'Class 7 - C', studentCount: 4, curriculumType: CurriculumType.middle),
  ClassInfo(id: 'class-7d', name: 'Class 7 - D', studentCount: 4, curriculumType: CurriculumType.middle),
  // Class 8
  ClassInfo(id: 'class-8a', name: 'Class 8 - A', studentCount: 4, curriculumType: CurriculumType.middle),
  ClassInfo(id: 'class-8b', name: 'Class 8 - B', studentCount: 4, curriculumType: CurriculumType.middle),
  ClassInfo(id: 'class-8c', name: 'Class 8 - C', studentCount: 4, curriculumType: CurriculumType.middle),
  ClassInfo(id: 'class-8d', name: 'Class 8 - D', studentCount: 4, curriculumType: CurriculumType.middle),
  // Class 9
  ClassInfo(id: 'class-9a', name: 'Class 9 - A', studentCount: 4, curriculumType: CurriculumType.board),
  ClassInfo(id: 'class-9b', name: 'Class 9 - B', studentCount: 4, curriculumType: CurriculumType.board),
  ClassInfo(id: 'class-9c', name: 'Class 9 - C', studentCount: 4, curriculumType: CurriculumType.board),
  ClassInfo(id: 'class-9d', name: 'Class 9 - D', studentCount: 4, curriculumType: CurriculumType.board),
  // Class 10
  ClassInfo(id: 'class-10a', name: 'Class 10 - A', studentCount: 4, curriculumType: CurriculumType.board),
  ClassInfo(id: 'class-10b', name: 'Class 10 - B', studentCount: 4, curriculumType: CurriculumType.board),
  ClassInfo(id: 'class-10c', name: 'Class 10 - C', studentCount: 4, curriculumType: CurriculumType.board),
  ClassInfo(id: 'class-10d', name: 'Class 10 - D', studentCount: 4, curriculumType: CurriculumType.board),
];

/// Default roster (all present) per class id. The repository copies these so
/// edits + saves don't mutate the seed.
Map<String, List<StudentAttendance>> seedRosters() {
  final map = <String, List<StudentAttendance>>{};

  // Existing static mappings to preserve compatibility with other modules:
  map['class-1a'] = [
    _row('demo-student-ayeshanaeem', 'Ayesha Naeem', '1A-01'),
    _row('std-class-1a-1', 'Ayaan Khan', '1A-02'),
    _row('std-class-1a-2', 'Fatima Noor', '1A-03'),
    _row('std-class-1a-3', 'Hania Malik', '1A-04'),
    // Demo student logins are seeded here so each account resolves to its OWN
    // roster identity (single source of truth). Without a row, an account would
    // resolve to no student — or to the wrong one via a fallback — leaking
    // another student's data (see student_providers.currentStudentIdProvider).
    _row('demo-student', 'Ali Hassan', '1A-05'),
    _row('demo-student-wayezamir', 'Wayez Amir', '1A-06'),
    _row('demo-student-hafsaeman', 'Hafsa Eman', '1A-07'),
  ];
  map['class-6a'] = [
    _row('std-01', 'Ayaan Khan', '6A-01'),
    _row('std-02', 'Fatima Noor', '6A-02'),
    _row('std-07', 'Hania Malik', '6A-03'),
    _row('std-08', 'Usman Tariq', '6A-04'),
  ];
  map['class-7b'] = [
    _row('std-03', 'Hassan Raza', '7B-01'),
    _row('std-04', 'Zainab Ali', '7B-02'),
    _row('std-09', 'Areeba Javed', '7B-03'),
  ];
  map['class-8a'] = [
    _row('std-05', 'Bilal Ahmed', '8A-01'),
    _row('std-06', 'Ibrahim Sheikh', '8A-02'),
    _row('std-10', 'Maryam Iqbal', '8A-03'),
  ];
  map['class-9a'] = [
    _row('std-19', 'Ayesha Siddiqua', '9A-01'),
    _row('std-20', 'Muhammad Ali', '9A-02'),
    _row('std-21', 'Zainab Fatima', '9A-03'),
    _row('std-22', 'Omar Farooq', '9A-04'),
    _row('std-23', 'Fatima Zahra', '9A-05'),
    _row('std-24', 'Hamza Ali', '9A-06'),
  ];
  map['class-10a'] = [
    _row('std-25', 'Mustafa Kamal', '10A-01'),
    _row('std-26', 'Aisha Bibi', '10A-02'),
  ];

  // For all other classes, generate dynamically:
  final studentsList = [
    'Ahmad Khan', 'Sana Malik', 'Usman Ali', 'Zara Yousuf',
    'Hamza Mahmood', 'Mariam Tariq', 'Ali Raza', 'Fatima Javed',
    'Bilal Sheikh', 'Hassan Bashir', 'Zainab Shah', 'Omer Farooq',
  ];

  for (final c in seedClasses) {
    if (map.containsKey(c.id)) continue;
    map[c.id] = [
      for (int i = 0; i < c.studentCount; i++)
        _row(
          'std-${c.id}-$i',
          studentsList[(c.id.hashCode + i) % studentsList.length],
          '${c.name.replaceAll("Class ", "").replaceAll(" - ", "")}-${i + 1}',
        )
    ];
  }

  // Inject dynamically registered extra students
  for (final extra in additionalRosterStudents) {
    final list = map[extra.classId] ?? [];
    if (!list.any((s) => s.studentId == extra.studentId)) {
      list.add(StudentAttendance(
        studentId: extra.studentId,
        studentName: extra.studentName,
        rollNo: extra.rollNo,
        status: AttendanceStatus.present,
      ));
    }
    map[extra.classId] = list;
  }

  return map;
}

class ExtraRosterStudent {
  final String studentId;
  final String studentName;
  final String rollNo;
  final String classId;

  const ExtraRosterStudent({
    required this.studentId,
    required this.studentName,
    required this.rollNo,
    required this.classId,
  });
}

final List<ExtraRosterStudent> additionalRosterStudents = [];

StudentAttendance _row(String id, String name, String roll) =>
    StudentAttendance(
      studentId: id,
      studentName: name,
      rollNo: roll,
      status: AttendanceStatus.present,
    );