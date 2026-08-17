/// The class-table grid shared by the monthly and the term performance
/// reports.
///
/// The reference sheets group two columns (Mark, Grade) under each subject
/// heading, which Flutter's [Table] cannot express, so the grid is laid out as
/// rows of fixed-width cells — the same widths in the header and the body keep
/// the two spanning rows aligned.
library;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_tokens.dart';
import '../controllers/class_performance_providers.dart';

const _rollWidth = 70.0;
const _nameWidth = 190.0;
const _markWidth = 62.0;
const _averageWidth = 78.0;
const _attendanceWidth = 92.0;

class PerformanceGrid extends StatelessWidget {
  const PerformanceGrid({
    super.key,
    required this.data,
    this.onStudentTap,
  });

  final ClassPerformance data;

  /// Opening a student's own sheet from their row.
  final void Function(PerformanceRow row)? onStudentTap;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final monthly = data.period.isMonthly;
    final subjects = data.subjects;

    final width =
        _rollWidth +
        _nameWidth +
        subjects.length * _markWidth * 2 +
        _averageWidth * 2 +
        _attendanceWidth * (monthly ? 2 : 1);

    // Wide tables scroll inside their own box rather than pushing the page
    // sideways.
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: SizedBox(
        width: width,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            _groupHeader(t, subjects, monthly),
            _labelHeader(t, subjects, monthly),
            for (var i = 0; i < data.rows.length; i++)
              _bodyRow(t, data.rows[i], subjects, monthly, striped: i.isOdd),
            _averageRow(t, subjects, monthly),
          ],
        ),
      ),
    );
  }

  Widget _groupHeader(AppTokens t, List<PerformanceSubject> subjects, bool monthly) {
    return Row(
      children: [
        _head(t, '', _rollWidth + _nameWidth),
        for (final s in subjects) _head(t, s.subjectName, _markWidth * 2),
        _head(t, 'Student Average', _averageWidth * 2),
        _head(t, 'Attendance', _attendanceWidth * (monthly ? 2 : 1)),
      ],
    );
  }

  Widget _labelHeader(AppTokens t, List<PerformanceSubject> subjects, bool monthly) {
    return Row(
      children: [
        _head(t, 'Roll No', _rollWidth, align: TextAlign.left),
        _head(t, 'Student Name', _nameWidth, align: TextAlign.left),
        for (final _ in subjects) ...[
          _head(t, 'Mark', _markWidth),
          _head(t, 'Grade', _markWidth),
        ],
        _head(t, 'Average Mark', _averageWidth),
        _head(t, 'Average Grade', _averageWidth),
        if (monthly) _head(t, 'Absent Days of Month', _attendanceWidth),
        _head(t, 'Absent Days of Term', _attendanceWidth),
      ],
    );
  }

  Widget _bodyRow(
    AppTokens t,
    PerformanceRow row,
    List<PerformanceSubject> subjects,
    bool monthly, {
    required bool striped,
  }) {
    final content = Row(
      children: [
        _body(t, row.rollNo, _rollWidth, align: TextAlign.left),
        _body(t, row.studentName, _nameWidth, align: TextAlign.left),
        for (final s in subjects) ...[
          _body(t, _mark(row.markFor(s.subjectId)), _markWidth),
          _body(t, row.gradeFor(s, data.scale) ?? '', _markWidth),
        ],
        _body(t, row.averageMark(subjects).toStringAsFixed(0), _averageWidth),
        _body(t, row.averageGrade(subjects, data.scale), _averageWidth),
        if (monthly) _body(t, '${row.absentDaysInPeriod}', _attendanceWidth),
        _body(t, '${row.absentDaysInTerm}', _attendanceWidth),
      ],
    );

    return Container(
      color: striped ? t.bg2 : t.surface,
      child: onStudentTap == null
          ? content
          : InkWell(onTap: () => onStudentTap!(row), child: content),
    );
  }

  Widget _averageRow(AppTokens t, List<PerformanceSubject> subjects, bool monthly) {
    return Row(
      children: [
        _head(t, '', _rollWidth),
        _head(t, 'Average of Subject', _nameWidth),
        for (final s in subjects) ...[
          _body(t, _mark(data.subjectAverage(s)), _markWidth, strong: true),
          _body(t, '', _markWidth),
        ],
        _body(t, '', _averageWidth),
        _body(t, '', _averageWidth),
        if (monthly) _body(t, '', _attendanceWidth),
        _body(t, '', _attendanceWidth),
      ],
    );
  }

  static String _mark(double? value) =>
      value == null ? '' : value.toStringAsFixed(0);

  Widget _head(
    AppTokens t,
    String text,
    double width, {
    TextAlign align = TextAlign.center,
  }) => Container(
    width: width,
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
    decoration: BoxDecoration(
      color: t.royal.withValues(alpha: 0.10),
      border: Border.all(color: t.border, width: 0.5),
    ),
    child: Text(
      text,
      textAlign: align,
      style: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w700,
        color: t.text,
      ),
    ),
  );

  Widget _body(
    AppTokens t,
    String text,
    double width, {
    TextAlign align = TextAlign.center,
    bool strong = false,
  }) => Container(
    width: width,
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
    decoration: BoxDecoration(
      border: Border.all(color: t.border, width: 0.5),
    ),
    child: Text(
      text,
      textAlign: align,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        fontSize: 12,
        fontWeight: strong ? FontWeight.w700 : FontWeight.w400,
        color: t.text,
      ),
    ),
  );
}
