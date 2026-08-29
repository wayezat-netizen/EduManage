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
  // Girls Campus - ECE
  ClassInfo(id: 'g-ece-1', name: 'ECE I (Girls)', studentCount: 15, curriculumType: CurriculumType.junior),
  ClassInfo(id: 'g-ece-2', name: 'ECE II (Girls)', studentCount: 12, curriculumType: CurriculumType.junior),
  ClassInfo(id: 'g-ece-3', name: 'ECE III (Girls)', studentCount: 14, curriculumType: CurriculumType.junior),
  // Girls Campus - Classes 1 to 5 (Junior)
  ClassInfo(id: 'g-class-1', name: 'Class 1 (Girls)', studentCount: 16, curriculumType: CurriculumType.junior),
  ClassInfo(id: 'g-class-2', name: 'Class 2 (Girls)', studentCount: 18, curriculumType: CurriculumType.junior),
  ClassInfo(id: 'g-class-3', name: 'Class 3 (Girls)', studentCount: 15, curriculumType: CurriculumType.junior),
  ClassInfo(id: 'g-class-4', name: 'Class 4 (Girls)', studentCount: 17, curriculumType: CurriculumType.junior),
  ClassInfo(id: 'g-class-5', name: 'Class 5 (Girls)', studentCount: 20, curriculumType: CurriculumType.junior),
  // Girls Campus - Classes 6 to 8 (Middle)
  ClassInfo(id: 'g-class-6', name: 'Class 6 (Girls)', studentCount: 19, curriculumType: CurriculumType.middle),
  ClassInfo(id: 'g-class-7', name: 'Class 7 (Girls)', studentCount: 21, curriculumType: CurriculumType.middle),
  ClassInfo(id: 'g-class-8', name: 'Class 8 (Girls)', studentCount: 18, curriculumType: CurriculumType.middle),
  // Girls Campus - Classes 9 & 10 (Board - SSC)
  ClassInfo(id: 'g-class-9a', name: 'Class 9 - A (Girls)', studentCount: 25, curriculumType: CurriculumType.board),
  ClassInfo(id: 'g-class-9b', name: 'Class 9 - B (Girls)', studentCount: 24, curriculumType: CurriculumType.board),
  ClassInfo(id: 'g-class-10a', name: 'Class 10 - A (Girls)', studentCount: 22, curriculumType: CurriculumType.board),
  ClassInfo(id: 'g-class-10b', name: 'Class 10 - B (Girls)', studentCount: 21, curriculumType: CurriculumType.board),
  // Girls Campus - Classes 11 & 12 (Cambridge - HSSC)
  ClassInfo(id: 'g-class-11', name: 'Class 11 (Girls)', studentCount: 15, curriculumType: CurriculumType.cambridge),
  ClassInfo(id: 'g-class-12', name: 'Class 12 (Girls)', studentCount: 16, curriculumType: CurriculumType.cambridge),

  // Boys Campus - Classes 6 to 9 (Middle & Board)
  ClassInfo(id: 'b-class-6', name: 'Class 6 (Boys)', studentCount: 22, curriculumType: CurriculumType.middle),
  ClassInfo(id: 'b-class-7', name: 'Class 7 (Boys)', studentCount: 20, curriculumType: CurriculumType.middle),
  ClassInfo(id: 'b-class-8', name: 'Class 8 (Boys)', studentCount: 24, curriculumType: CurriculumType.middle),
  ClassInfo(id: 'b-class-9', name: 'Class 9 (Boys)', studentCount: 25, curriculumType: CurriculumType.board),
];

Map<String, List<StudentAttendance>>? _rosterCache;
int _rosterCacheExtras = -1;

/// Default roster (all present) per class id. The repository copies these so
/// edits + saves don't mutate the seed.
///
/// Memoized: this builds ~300 [StudentAttendance] objects across every class,
/// and it is the single source of truth the whole app reads students from — so
/// it was being called from inside per-row `.where()` predicates and rebuilding
/// the entire map for every row of every table, on every frame. The only input
/// that can change the result is [additionalRosterStudents], which is
/// append-only (auth registration), so its length is a sufficient cache key.
///
/// Callers must treat the result as read-only; every current one either reads
/// or copies out with `List.of(...)`. Do not mutate the returned map or lists —
/// they are now shared, not freshly built per call.
Map<String, List<StudentAttendance>> seedRosters() {
  final cached = _rosterCache;
  if (cached != null && _rosterCacheExtras == additionalRosterStudents.length) {
    return cached;
  }
  final map = <String, List<StudentAttendance>>{};

  // Existing static mappings to preserve compatibility with other modules:
  map['g-class-1'] = [
    _row('demo-student-ayeshanaeem', 'Ayesha Naeem', 'G1-01'),
    _row('std-class-1a-1', 'Anaya Khan', 'G1-02'),
    _row('std-class-1a-2', 'Fatima Noor', 'G1-03'),
    _row('std-class-1a-3', 'Hania Malik', 'G1-04'),
    // Demo student logins are seeded here so each account resolves to its OWN
    // roster identity (single source of truth). Without a row, an account would
    // resolve to no student — or to the wrong one via a fallback — leaking
    // another student's data (see student_providers.currentStudentIdProvider).
    _row('demo-student', 'Aiman Hassan', 'G1-05'),
    _row('demo-student-wayezamir', 'Areeba Amir', 'G1-06'),
    _row('demo-student-hafsaeman', 'Hafsa Eman', 'G1-07'),
  ];
  map['g-class-6'] = [
    _row('std-01', 'Areeba Khan', 'G6-01'),
    _row('std-02', 'Fatima Noor', 'G6-02'),
    _row('std-07', 'Hania Malik', 'G6-03'),
    _row('std-08', 'Alina Tariq', 'G6-04'),
  ];
  map['g-class-7'] = [
    _row('std-03', 'Hafsa Raza', 'G7-01'),
    _row('std-04', 'Zainab Ali', 'G7-02'),
    _row('std-09', 'Areeba Javed', 'G7-03'),
  ];
  map['g-class-8'] = [
    _row('std-05', 'Bushra Ahmed', 'G8-01'),
    _row('std-06', 'Iqra Sheikh', 'G8-02'),
    _row('std-10', 'Maryam Iqbal', 'G8-03'),
  ];
  map['g-class-9a'] = [
    _row('std-19', 'Ayesha Siddiqua', 'G9A-01'),
    _row('std-20', 'Mahnoor Ali', 'G9A-02'),
    _row('std-21', 'Zainab Fatima', 'G9A-03'),
    _row('std-22', 'Aiman Farooq', 'G9A-04'),
    _row('std-23', 'Fatima Zahra', 'G9A-05'),
    _row('std-24', 'Hania Ali', 'G9A-06'),
  ];
  map['g-class-10a'] = [
    _row('std-25', 'Mariam Kamal', 'G10A-01'),
    _row('std-26', 'Aisha Bibi', 'G10A-02'),
  ];

  // For all other classes, generate dynamically:
  const girlsNames = [
    'Areeba Khan', 'Sana Malik', 'Zara Yousuf', 'Mariam Tariq',
    'Fatima Javed', 'Zainab Shah', 'Hafsa Ahmed', 'Iqra Sheikh',
    'Anaya Raza', 'Mahnoor Bashir', 'Hania Ali', 'Laiba Farooq',
  ];
  const boysNames = [
    'Ahmad Khan', 'Usman Ali', 'Hamza Mahmood', 'Ali Raza',
    'Bilal Sheikh', 'Hassan Bashir', 'Omer Farooq', 'Ibrahim Tariq',
    'Ayaan Javed', 'Saad Ahmed', 'Zain Malik', 'Musa Yousuf',
  ];

  for (final c in seedClasses) {
    if (map.containsKey(c.id)) continue;
    map[c.id] = [
      for (int i = 0; i < c.studentCount; i++)
        _row(
          'std-${c.id}-$i',
          (c.id.startsWith('g-') ? girlsNames : boysNames)[
              (c.id.hashCode + i) % girlsNames.length],
          '${c.name.replaceAll("Class ", "").split(" ").first}-${i + 1}',
        )
    ];
  }

  // Every demo class must be useful in the dashboard, CMR, and exam flows.
  // Some hand-written rosters above predated the wider class catalogue and
  // contained only two to seven pupils. Top those up to ten so selecting any
  // class always opens a meaningful roster with marks, without changing live
  // Supabase data.
  for (final c in seedClasses) {
    final students = map[c.id]!;
    for (var i = students.length; i < 10; i++) {
      final names = c.id.startsWith('g-') ? girlsNames : boysNames;
      students.add(
        _row(
          'std-${c.id}-supplement-$i',
          names[(c.id.hashCode + i) % names.length],
          '${c.name.replaceAll("Class ", "").split(" ").first}-${i + 1}',
        ),
      );
    }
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

  _rosterCache = map;
  _rosterCacheExtras = additionalRosterStudents.length;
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
