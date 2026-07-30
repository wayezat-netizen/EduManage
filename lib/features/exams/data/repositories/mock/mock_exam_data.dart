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

List<ExamSubject> seedSubjectsForClass(String classId) {
  List<String> subjectNames;
  if (classId.contains('ece')) {
    subjectNames = ['English', 'Sindhi', 'Math', 'General Knowledge', 'Art'];
  } else if (classId.contains('class-1') || classId.contains('class-2')) {
    subjectNames = ['English', 'Math', 'Sindhi', 'Science', 'S.St', 'Urdu', 'Islamiyat', 'Art'];
  } else if (classId.contains('class-3') || classId.contains('class-4') || classId.contains('class-5')) {
    subjectNames = ['English', 'Math', 'Sindhi', 'Science', 'S.St', 'Urdu', 'Islamiyat', 'Art', 'Computer'];
  } else if (classId.contains('class-6') || classId.contains('class-7') || classId.contains('class-8')) {
    subjectNames = ['English', 'Math', 'Science', 'S.St', 'Computer', 'Islamiat', 'H.Q', 'Urdu', 'Sindhi'];
  } else if (classId.contains('class-9')) {
    subjectNames = ['English', 'Math', 'Biology', 'Computer Science', 'Chemistry', 'Physics', 'Islamiat', 'Sindhi'];
  } else if (classId.contains('class-10')) {
    subjectNames = ['English', 'Math', 'Biology', 'Computer Science', 'Chemistry', 'Physics', 'Pakistan Study', 'Urdu'];
  } else if (classId.contains('class-11')) {
    subjectNames = ['English', 'Physics', 'Urdu', 'Islamiat', 'Math', 'Biology', 'Chemistry', 'Computer Science'];
  } else if (classId.contains('class-12')) {
    subjectNames = ['English', 'Physics', 'P.S', 'Sindhi', 'Math', 'Biology', 'Chemistry', 'Computer Science'];
  } else {
    subjectNames = ['English', 'Math', 'Science'];
  }

  return [
    for (final name in subjectNames)
      ExamSubject(
        subjectId: name.toLowerCase().replaceAll(' ', '_'),
        subjectName: name,
        maxMarks: 100,
      )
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
