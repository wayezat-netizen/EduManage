/// Seed data for the Phase-1 in-memory exam repositories. Derived from the
/// shared roster (`mock_attendance_data.dart`) so exams/marks reference the SAME
/// classes/students as Attendance/Finance. Replaced by Supabase in Phase 2.
///
/// Each roster class gets one fully-marked "Mid Term" exam (so Results/Report
/// Card render with data); "Start Term Examination" creates further, initially
/// blank, exams for marks entry.
library;

import '../../../../../core/constants/app_constants.dart';
import '../../../../attendance/data/repositories/mock/mock_attendance_data.dart'
    as roster;
import '../../../domain/entities/exam.dart';
import '../../../domain/entities/mark.dart';

const _schoolId = 'demo-school';

/// The school's subject list for a class, keyed by whatever identifies it —
/// a seeded class id (`g-class-9a`) or the class/section's own name (`9-A`,
/// `Grade 9`, `ECE 1`). Matching on the name matters against the school
/// database, where the id is a uuid and carries no grade at all.
List<ExamSubject> seedSubjectsForClass(String classKey) {
  final key = classKey.toLowerCase();
  // A uuid has no grade in it; guessing one out of its hex would hand the
  // class somebody else's subjects.
  final grade = key.length > 24
      ? null
      : int.tryParse(RegExp(r'\d{1,2}').firstMatch(key)?.group(0) ?? '');

  final List<String> subjectNames;
  if (key.contains('ece')) {
    subjectNames = ['English', 'Sindhi', 'Math', 'General Knowledge', 'Art'];
  } else {
    subjectNames = switch (grade) {
      1 || 2 => ['English', 'Math', 'Sindhi', 'Science', 'S.St', 'Urdu', 'Islamiyat', 'Art'],
      3 || 4 || 5 => ['English', 'Math', 'Sindhi', 'Science', 'S.St', 'Urdu', 'Islamiyat', 'Art', 'Computer'],
      6 || 7 || 8 => ['English', 'Math', 'Science', 'S.St', 'Computer', 'Islamiat', 'H.Q', 'Urdu', 'Sindhi'],
      9 => ['English', 'Math', 'Biology', 'Computer Science', 'Chemistry', 'Physics', 'Islamiat', 'Sindhi'],
      10 => ['English', 'Math', 'Biology', 'Computer Science', 'Chemistry', 'Physics', 'Pakistan Study', 'Urdu'],
      11 => ['English', 'Physics', 'Urdu', 'Islamiat', 'Math', 'Biology', 'Chemistry', 'Computer Science'],
      12 => ['English', 'Physics', 'P.S', 'Sindhi', 'Math', 'Biology', 'Chemistry', 'Computer Science'],
      _ => ['English', 'Math', 'Science'],
    };
  }

  return [
    for (final name in subjectNames)
      ExamSubject(
        subjectId: name.toLowerCase().replaceAll(' ', '_'),
        subjectName: name,
        maxMarks: 100,
      ),
  ];
}

/// The graded subjects for a curriculum track (each out of 100).
List<ExamSubject> seedSubjects(String curriculumType) {
  return switch (curriculumType) {
    CurriculumType.board => seedSubjectsForClass('g-class-9a'),
    CurriculumType.cambridge => seedSubjectsForClass('g-class-11'),
    CurriculumType.middle => seedSubjectsForClass('g-class-6'),
    _ => seedSubjectsForClass('g-class-1'),
  };
}

/// One "Mid Term" and "Final Term" exam per roster class.
List<Exam> seedExams() => [
  for (final c in roster.seedClasses) ...[
    Exam(
      id: 'exam-${c.id}-mid',
      schoolId: _schoolId,
      curriculumType: c.curriculumType,
      classId: c.id,
      className: c.name,
      termName: 'First Term (Mid Term 2026-27)',
      name: 'Mid Term Examination',
      subjects: seedSubjectsForClass(c.id),
    ),
    Exam(
      id: 'exam-${c.id}-final',
      schoolId: _schoolId,
      curriculumType: c.curriculumType,
      classId: c.id,
      className: c.name,
      termName: 'Annual term (Final Term 2026-27)',
      name: 'Final Term Examination',
      subjects: seedSubjectsForClass(c.id),
    ),
  ]
];

/// The class a student belongs to (Phase-1 roster lookup). null if unknown.
String? classIdForStudent(String studentId) {
  for (final entry in roster.seedRosters().entries) {
    if (entry.value.any((s) => s.studentId == studentId)) return entry.key;
  }
  return null;
}

/// Deterministic mark (out of [maxMarks]) for a student+subject — spread ~35–94%
/// so results include a realistic mix of grades and the odd fail.
double _mark(String studentId, String subjectId, double maxMarks) {
  final seed = (studentId + subjectId).codeUnits.fold<int>(0, (a, b) => a + b);
  final pct = 35 + (seed % 60); // 35..94
  return (pct / 100 * maxMarks).roundToDouble();
}

/// Fully-populated marks for every seeded exam (all students × all subjects).
List<Mark> seedMarks() {
  final rosters = roster.seedRosters();
  final marks = <Mark>[];
  for (final exam in seedExams()) {
    final students = rosters[exam.classId] ?? const [];
    for (final st in students) {
      for (final subj in exam.subjects) {
        marks.add(
          Mark(
            examId: exam.id,
            studentId: st.studentId,
            studentName: st.studentName,
            subjectId: subj.subjectId,
            marksObtained: _mark(st.studentId, subj.subjectId, subj.maxMarks),
          ),
        );
      }
    }
  }
  return marks;
}
