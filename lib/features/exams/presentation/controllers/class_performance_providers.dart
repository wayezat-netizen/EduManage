/// The aggregation behind the three performance reports: one class, one
/// [ReportPeriod], every student's per-subject marks and grades alongside the
/// attendance that period cost them.
///
/// Everything the Monthly Class Table, the Term Class Table and the single
/// student's performance page show is computed here exactly once, so the three
/// screens can never disagree about an average.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../attendance/domain/entities/student_attendance.dart';
import '../../../attendance/presentation/controllers/attendance_providers.dart';
import '../../../students/domain/entities/student.dart';
import '../../../students/presentation/controllers/student_providers.dart'
    as students;
import '../../../teachers/presentation/controllers/staff_list_controller.dart';
import '../../domain/entities/exam.dart';
import '../../domain/entities/grade_scale.dart';
import '../../domain/entities/mark.dart';
import '../../domain/entities/report_period.dart';
import 'exam_providers.dart';

/// A subject column of the report. The reference sheets show the same subject
/// name twice when a class sits two papers for it, so columns are keyed by
/// subject id, never by name.
class PerformanceSubject {
  const PerformanceSubject({
    required this.subjectId,
    required this.subjectName,
    required this.maxMarks,
  });

  final String subjectId;
  final String subjectName;
  final double maxMarks;
}

/// One student's line in the class table.
class PerformanceRow {
  const PerformanceRow({
    required this.studentId,
    required this.studentName,
    required this.rollNo,
    required this.marksBySubject,
    required this.absentDaysInPeriod,
    required this.absentDaysInTerm,
  });

  final String studentId;
  final String studentName;
  final String rollNo;

  /// subjectId → mark, absent when the paper was not sat or not entered.
  final Map<String, double> marksBySubject;

  /// Absences inside the report's own window — the month on a monthly report,
  /// the term on a term report.
  final int absentDaysInPeriod;

  /// Absences across the whole term, on both report kinds.
  final int absentDaysInTerm;

  double? markFor(String subjectId) => marksBySubject[subjectId];

  /// Percentage for one subject, or null when there is no mark.
  double? percentFor(PerformanceSubject subject) {
    final mark = marksBySubject[subject.subjectId];
    if (mark == null || subject.maxMarks <= 0) return null;
    return (mark / subject.maxMarks) * 100;
  }

  /// Letter grade for one subject, or null when there is no mark to grade —
  /// so the tables and the PDFs cannot each invent their own blank.
  String? gradeFor(PerformanceSubject subject, GradeScale scale) {
    final percent = percentFor(subject);
    return percent == null ? null : scale.gradeFor(percent);
  }

  /// Mean of the marks actually entered. A student with nothing entered
  /// averages zero, which is what the reference sheets print.
  double averageMark(List<PerformanceSubject> subjects) {
    final entered = [
      for (final s in subjects)
        if (marksBySubject[s.subjectId] != null) marksBySubject[s.subjectId]!,
    ];
    if (entered.isEmpty) return 0;
    return entered.reduce((a, b) => a + b) / entered.length;
  }

  /// Mean percentage across the subjects that have a mark — what the grade is
  /// read from, so a 50-mark paper cannot outweigh a 100-mark one.
  double averagePercent(List<PerformanceSubject> subjects) {
    final percents = [
      for (final s in subjects)
        if (percentFor(s) != null) percentFor(s)!,
    ];
    if (percents.isEmpty) return 0;
    return percents.reduce((a, b) => a + b) / percents.length;
  }

  String averageGrade(List<PerformanceSubject> subjects, GradeScale scale) =>
      scale.gradeFor(averagePercent(subjects));
}

/// Everything one report needs.
class ClassPerformance {
  const ClassPerformance({
    required this.className,
    required this.classTeacherName,
    required this.period,
    required this.subjects,
    required this.rows,
    required this.schoolDaysInPeriod,
    required this.schoolDaysInTerm,
    required this.scale,
  });

  final String className;

  /// Empty when no staff member is recorded as this class's teacher.
  final String classTeacherName;
  final ReportPeriod period;
  final List<PerformanceSubject> subjects;
  final List<PerformanceRow> rows;

  /// Days attendance was actually taken — the report's "Total Attendance Days"
  /// footer. Derived from the register itself rather than a holiday calendar.
  final int schoolDaysInPeriod;
  final int schoolDaysInTerm;
  final GradeScale scale;

  /// The "Average of Subject" footer row: the class mean for one column,
  /// across the students who have a mark in it. Null when nobody does.
  double? subjectAverage(PerformanceSubject subject) {
    final marks = [
      for (final r in rows)
        if (r.markFor(subject.subjectId) != null) r.markFor(subject.subjectId)!,
    ];
    if (marks.isEmpty) return null;
    return marks.reduce((a, b) => a + b) / marks.length;
  }

  /// The same figure as a percentage — the class average a single student's
  /// report card is compared against.
  double? subjectAveragePercent(PerformanceSubject subject) {
    final average = subjectAverage(subject);
    if (average == null || subject.maxMarks <= 0) return null;
    return (average / subject.maxMarks) * 100;
  }

  PerformanceRow? rowFor(String studentId) =>
      rows.where((r) => r.studentId == studentId).firstOrNull;
}

/// Identifies a report. Kept to plain values so Riverpod's family equality
/// works without a wrapper: [month] is null for a term report.
typedef ClassPerformanceArgs = ({
  String curriculumType,
  String classId,
  String termId,
  DateTime? month,
});

final classPerformanceProvider = FutureProvider.autoDispose
    .family<ClassPerformance, ClassPerformanceArgs>((ref, args) async {
      final terms = await ref.watch(termsProvider.future);
      final term = terms.where((t) => t.id == args.termId).firstOrNull;
      if (term == null) {
        throw StateError('Term ${args.termId} is not in the academic calendar.');
      }
      final period = args.month == null
          ? ReportPeriod.term(term)
          : ReportPeriod.month(term, args.month!);

      // ── Exams in scope ───────────────────────────────────────────────────
      final examsResult = await ref
          .watch(examRepositoryProvider)
          .fetchExams(args.curriculumType);
      final exams = examsResult
          .getOrElse((failure) => throw failure)
          .where((e) => e.classId == args.classId && e.termName == term.name)
          .where((e) => !period.isMonthly || _heldInPeriod(e, period))
          .toList();

      // ── Subject columns, in the order the exams declare them ─────────────
      final subjects = <PerformanceSubject>[];
      final seenSubjectIds = <String>{};
      for (final exam in exams) {
        for (final s in exam.subjects) {
          if (seenSubjectIds.add(s.subjectId)) {
            subjects.add(
              PerformanceSubject(
                subjectId: s.subjectId,
                subjectName: s.subjectName,
                maxMarks: s.maxMarks,
              ),
            );
          }
        }
      }

      // ── Marks, one fetch per exam (the repository has no bulk read) ──────
      // studentId → subjectId → every mark recorded in the period, so a
      // subject examined twice averages rather than the last one winning.
      final marksByStudent = <String, Map<String, List<double>>>{};
      final namesFromMarks = <String, String>{};
      final markRepository = ref.watch(markRepositoryProvider);
      for (final exam in exams) {
        final result = await markRepository.fetchExamMarks(exam.id);
        final marks = result.getOrElse((failure) => throw failure);
        for (final Mark m in marks) {
          namesFromMarks[m.studentId] = m.studentName;
          if (m.marksObtained == null) continue;
          ((marksByStudent[m.studentId] ??= {})[m.subjectId] ??= []).add(
            m.marksObtained!,
          );
        }
      }

      // ── One pass over the register ──────────────────────────────────────
      final attendance = await _tallyAttendance(ref, args.classId, period);

      // The Students directory is the roster of record. Attendance records are
      // created only after a teacher marks a day, so using them as the roster
      // would leave this report blank for a new or unmarked class.
      final enrolledStudents = await ref.watch(students.studentsProvider.future);
      final studentsById = <String, Student>{
        for (final student in enrolledStudents)
          if (student.classId == args.classId)
            student.id: student,
      };

      // Attendance and marks also contribute their students to preserve
      // historical report rows when a student is moved after a term ends.
      final studentIds = <String>{
        ...studentsById.keys,
        ...attendance.names.keys,
        ...namesFromMarks.keys,
      };

      final rows = <PerformanceRow>[
        for (final id in studentIds)
          PerformanceRow(
            studentId: id,
            studentName:
                studentsById[id]?.displayName ??
                attendance.names[id] ??
                namesFromMarks[id] ??
                id,
            rollNo: studentsById[id]?.rollNumber ?? attendance.rollNos[id] ?? '',
            marksBySubject: {
              for (final entry in (marksByStudent[id] ?? const {}).entries)
                entry.key:
                    entry.value.reduce((a, b) => a + b) / entry.value.length,
            },
            absentDaysInPeriod: attendance.absencesInPeriod[id] ?? 0,
            absentDaysInTerm: attendance.absencesInTerm[id] ?? 0,
          ),
      ]..sort((a, b) => a.studentName.compareTo(b.studentName));

      final className =
          exams.isNotEmpty
              ? exams.first.className
              : studentsById.values.firstOrNull?.className ??
                    attendance.className;

      return ClassPerformance(
        className: className,
        classTeacherName: await _classTeacherName(
          ref,
          className,
        ),
        period: period,
        subjects: subjects,
        rows: rows,
        schoolDaysInPeriod: attendance.schoolDaysInPeriod,
        schoolDaysInTerm: attendance.schoolDaysInTerm,
        scale: GradeScale.standard,
      );
    });

bool _heldInPeriod(Exam exam, ReportPeriod period) {
  final held = exam.heldOn;
  if (held == null) return false;
  final day = DateTime(held.year, held.month, held.day);
  return !day.isBefore(period.start) && !day.isAfter(period.end);
}

class _AttendanceTally {
  _AttendanceTally();

  final names = <String, String>{};
  final rollNos = <String, String>{};
  final absencesInPeriod = <String, int>{};
  final absencesInTerm = <String, int>{};
  int schoolDaysInPeriod = 0;
  int schoolDaysInTerm = 0;
  String className = '';
}

/// Walks the term day by day exactly once, filling both the term totals and
/// the report period's own totals. Every day's call returns the whole class,
/// so this is one query per school day — not one per student per day.
Future<_AttendanceTally> _tallyAttendance(
  Ref ref,
  String classId,
  ReportPeriod period,
) async {
  final repository = ref.watch(attendanceRepositoryProvider);
  final tally = _AttendanceTally();

  // Never read into the future: days that have not happened are not absences.
  final today = dateOnly(DateTime.now());
  var end = period.termEnd;
  if (end.isAfter(today)) end = today;
  if (end.isBefore(period.termStart)) return tally;

  // ONE read for the whole term. This used to be a day-by-day loop, which is
  // two remote queries per school day — around 220 sequential round trips for
  // a five-month term. Offline that was merely slow; against the live database
  // it was enough to hang the app when a report was generated.
  final result = await repository.rosterForRange(
    classId: classId,
    from: period.termStart,
    to: end,
  );
  final byDay = result.getOrElse(
    (_) => const <DateTime, List<StudentAttendance>>{},
  );

  for (final day in byDay.keys.toList()..sort()) {
    final roster = byDay[day]!;
    // A day nobody was marked on is not a school day.
    if (roster.isEmpty) continue;
    if (day.weekday == DateTime.saturday || day.weekday == DateTime.sunday) {
      continue;
    }

    final inPeriod = !day.isBefore(period.start) && !day.isAfter(period.end);
    tally.schoolDaysInTerm++;
    if (inPeriod) tally.schoolDaysInPeriod++;

    for (final entry in roster) {
      tally.names[entry.studentId] = entry.studentName;
      tally.rollNos[entry.studentId] = entry.rollNo;
      if (entry.status != AttendanceStatus.absent) continue;
      tally.absencesInTerm[entry.studentId] =
          (tally.absencesInTerm[entry.studentId] ?? 0) + 1;
      if (inPeriod) {
        tally.absencesInPeriod[entry.studentId] =
            (tally.absencesInPeriod[entry.studentId] ?? 0) + 1;
      }
    }
  }
  return tally;
}

/// The staff member recorded as this class's teacher, for the report header.
Future<String> _classTeacherName(Ref ref, String className) async {
  if (className.isEmpty) return '';
  final staff = await ref.watch(staffListControllerProvider.future);
  return staff
          .where((s) => s.classTeacherOf == className)
          .map((s) => s.fullName)
          .firstOrNull ??
      '';
}

/// One student's slice of the same aggregate — the per-student performance
/// page reads this so its figures are the class table's figures.
typedef StudentPerformanceArgs = ({
  String curriculumType,
  String classId,
  String termId,
  DateTime? month,
  String studentId,
});

final studentPerformanceProvider = FutureProvider.autoDispose
    .family<({ClassPerformance klass, PerformanceRow? row}), StudentPerformanceArgs>((
      ref,
      args,
    ) async {
      final klass = await ref.watch(
        classPerformanceProvider((
          curriculumType: args.curriculumType,
          classId: args.classId,
          termId: args.termId,
          month: args.month,
        )).future,
      );
      return (klass: klass, row: klass.rowFor(args.studentId));
    });
