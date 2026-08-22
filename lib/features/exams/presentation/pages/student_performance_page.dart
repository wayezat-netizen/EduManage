/// One student's performance sheet — the reference site's "My Performance"
/// page: their marks and grades beside the class average, the same comparison
/// as a bar chart, and the attendance behind the period.
///
/// Reads the same aggregate the class table does, so the two can never print
/// different numbers for the same student.
library;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../attendance/presentation/controllers/attendance_providers.dart'
    show teacherClassesProvider;
import '../../../student/presentation/controllers/student_providers.dart';
import '../../domain/entities/report_period.dart';
import '../controllers/class_performance_providers.dart';
import '../controllers/exam_providers.dart';
import '../performance_pdf.dart';
import '../widgets/grade_legend.dart';

class StudentPerformancePage extends ConsumerWidget {
  const StudentPerformancePage({
    super.key,
    required this.curriculumType,
    required this.classId,
    required this.termId,
    required this.studentId,
    this.month,
  });

  final String curriculumType;
  final String classId;
  final String termId;
  final String studentId;

  /// Null for a term sheet.
  final DateTime? month;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final args = (
      curriculumType: curriculumType,
      classId: classId,
      termId: termId,
      month: month,
      studentId: studentId,
    );
    final performance = ref.watch(studentPerformanceProvider(args));

    return Scaffold(
      appBar: AppBar(title: const Text('My Performance')),
      body: SafeArea(
        child: performance.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => Center(
            child: EmptyState(
              icon: Icons.error_outline_rounded,
              title: 'Could not load this performance sheet',
              message: '$error',
            ),
          ),
          data: (result) {
            final row = result.row;
            if (row == null) {
              return const Center(
                child: EmptyState(
                  icon: Icons.person_off_rounded,
                  title: 'Student not on this register',
                  message:
                      'This student has no marks or attendance in the selected '
                      'period.',
                ),
              );
            }
            return StudentPerformanceView(data: result.klass, row: row);
          },
        ),
      ),
    );
  }
}

/// The Student portal's own entry: no pickers for class or student — those are
/// who they are — just the period, defaulting to the term that contains today.
class StudentOwnPerformancePage extends ConsumerStatefulWidget {
  const StudentOwnPerformancePage({super.key});

  @override
  ConsumerState<StudentOwnPerformancePage> createState() =>
      _StudentOwnPerformancePageState();
}

class _StudentOwnPerformancePageState
    extends ConsumerState<StudentOwnPerformancePage> {
  String? _termId;
  DateTime? _month;
  bool _monthly = true;

  @override
  Widget build(BuildContext context) {
    final studentAsync = ref.watch(currentStudentProvider);
    final termsAsync = ref.watch(termsProvider);

    return PageScaffold(
      title: 'My Performance',
      subtitle: 'Your marks against the class average, month by month.',
      icon: Icons.insights_rounded,
      child: studentAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => EmptyState(
          icon: Icons.error_outline_rounded,
          title: 'Could not load your profile',
          message: '$error',
        ),
        data: (student) {
          final classId = student?.classId;
          if (student == null || classId == null || classId.isEmpty) {
            return const EmptyState(
              icon: Icons.person_off_rounded,
              title: 'No class on your record',
              message:
                  'Your performance sheet needs a class. Ask the office to '
                  'complete your enrolment.',
            );
          }
          // The curriculum comes from the school's own section catalogue. It
          // used to be looked up in the offline `seedClasses` constant, so a
          // student in a live class always fell through to "not mapped to a
          // curriculum" and never saw a performance sheet at all.
          final curriculum = (ref
                      .watch(teacherClassesProvider)
                      .valueOrNull ??
                  const [])
              .where((c) => c.id == classId)
              .map((c) => c.curriculumType)
              .firstOrNull;
          if (curriculum == null) {
            return const EmptyState(
              icon: Icons.school_rounded,
              title: 'Class not in the curriculum list',
              message: 'Your class is not mapped to a curriculum yet.',
            );
          }

          return termsAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, _) => EmptyState(
              icon: Icons.error_outline_rounded,
              title: 'Could not load the academic calendar',
              message: '$error',
            ),
            data: (terms) {
              if (terms.isEmpty) {
                return const EmptyState(
                  icon: Icons.calendar_today_rounded,
                  title: 'No terms defined',
                );
              }
              final now = DateTime.now();
              final term = terms.firstWhere(
                (t) => t.id == _termId,
                orElse: () => terms.firstWhere(
                  (t) =>
                      !now.isBefore(t.startDate) && !now.isAfter(t.endDate),
                  orElse: () => terms.first,
                ),
              );
              final months = ReportPeriod.term(term).monthsInTerm;
              final month = _monthly
                  ? (months.any(
                          (m) =>
                              _month != null &&
                              m.year == _month!.year &&
                              m.month == _month!.month,
                        )
                        ? _month
                        : months.firstOrNull)
                  : null;

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AppCard(
                    child: Wrap(
                      spacing: 16,
                      runSpacing: 12,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        SizedBox(
                          width: 200,
                          child: AppDropdownField<String>(
                            label: 'Term',
                            value: term.id,
                            items: [for (final t in terms) (t.id, t.name)],
                            onChanged: (v) => setState(() {
                              _termId = v;
                              _month = null;
                            }),
                          ),
                        ),
                        SegmentedButton<bool>(
                          showSelectedIcon: false,
                          segments: const [
                            ButtonSegment(value: true, label: Text('Monthly')),
                            ButtonSegment(value: false, label: Text('Term')),
                          ],
                          selected: {_monthly},
                          onSelectionChanged: (s) =>
                              setState(() => _monthly = s.first),
                        ),
                        if (_monthly && month != null)
                          SizedBox(
                            width: 180,
                            child: AppDropdownField<DateTime>(
                              label: 'Month',
                              value: month,
                              items: [
                                for (final m in months)
                                  (m, ReportPeriod.monthName(m)),
                              ],
                              onChanged: (v) => setState(() => _month = v),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  _sheet(curriculum, classId, term.id, month, student.id),
                ],
              );
            },
          );
        },
      ),
    );
  }

  Widget _sheet(
    String curriculumType,
    String classId,
    String termId,
    DateTime? month,
    String studentId,
  ) {
    final performance = ref.watch(
      studentPerformanceProvider((
        curriculumType: curriculumType,
        classId: classId,
        termId: termId,
        month: month,
        studentId: studentId,
      )),
    );
    return performance.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => EmptyState(
        icon: Icons.error_outline_rounded,
        title: 'Could not load your performance',
        message: '$error',
      ),
      data: (result) {
        final row = result.row;
        if (row == null) {
          return const EmptyState(
            icon: Icons.insights_rounded,
            title: 'Nothing recorded yet',
            message:
                'No marks or attendance have been entered for you in this '
                'period.',
          );
        }
        return StudentPerformanceView(data: result.klass, row: row);
      },
    );
  }
}

/// The sheet itself, so the Student portal can drop it straight into its own
/// page chrome.
class StudentPerformanceView extends StatelessWidget {
  const StudentPerformanceView({
    super.key,
    required this.data,
    required this.row,
  });

  final ClassPerformance data;
  final PerformanceRow row;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final subjects = data.subjects;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'My Performance — ${data.period.label}',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: t.text,
                  ),
                ),
              ),
              AppButton(
                label: 'Print Result',
                icon: Icons.print_outlined,
                variant: AppButtonVariant.ghost,
                onPressed: () => guardedAction(
                      context,
                      () => printStudentPerformance(data: data, row: row),
                      failureMessage: 'Could not print the sheet',
                    ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _identity(t),
          const SizedBox(height: 16),
          LayoutBuilder(
            builder: (context, c) {
              final resultCard = _resultTable(t, subjects);
              final chartCard = _chart(t, subjects);
              // Side by side on a desktop, stacked on a phone.
              if (c.maxWidth < 860) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    resultCard,
                    const SizedBox(height: 16),
                    chartCard,
                  ],
                );
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: resultCard),
                  const SizedBox(width: 16),
                  Expanded(child: chartCard),
                ],
              );
            },
          ),
          const SizedBox(height: 16),
          _attendance(t),
          const SizedBox(height: 16),
          GradeLegend(scale: data.scale),
        ],
      ),
    );
  }

  Widget _identity(AppTokens t) => AppCard(
    child: Wrap(
      spacing: 32,
      runSpacing: 10,
      children: [
        _kv(t, 'Roll No', row.rollNo.isEmpty ? '—' : row.rollNo),
        _kv(t, 'Name', row.studentName),
        _kv(t, 'Class', data.className),
        _kv(
          t,
          'Class Teacher',
          data.classTeacherName.isEmpty ? '—' : data.classTeacherName,
        ),
      ],
    ),
  );

  Widget _resultTable(AppTokens t, List<PerformanceSubject> subjects) {
    if (subjects.isEmpty) {
      return const AppCard(
        child: EmptyState(
          icon: Icons.grade_rounded,
          title: 'No subjects examined',
          message: 'No exam covers this class in the selected period.',
        ),
      );
    }
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'RESULT',
            style: TextStyle(
              fontSize: 11,
              letterSpacing: 0.8,
              fontWeight: FontWeight.w700,
              color: t.gray,
            ),
          ),
          const SizedBox(height: 10),
          Table(
            border: TableBorder.all(color: t.border, width: 0.5),
            columnWidths: const {
              0: FlexColumnWidth(),
              1: FixedColumnWidth(64),
              2: FixedColumnWidth(64),
              3: FixedColumnWidth(96),
            },
            children: [
              TableRow(
                decoration: BoxDecoration(
                  color: t.royal.withValues(alpha: 0.10),
                ),
                children: [
                  _th(t, 'Subjects', align: TextAlign.left),
                  _th(t, 'Mark'),
                  _th(t, 'Grade'),
                  _th(t, 'Class Average'),
                ],
              ),
              for (final s in subjects)
                TableRow(
                  children: [
                    _td(t, s.subjectName, align: TextAlign.left),
                    _td(t, _mark(row.markFor(s.subjectId))),
                    _td(t, row.gradeFor(s, data.scale) ?? ''),
                    _td(t, _mark(data.subjectAverage(s))),
                  ],
                ),
              TableRow(
                decoration: BoxDecoration(
                  color: t.royal.withValues(alpha: 0.10),
                ),
                children: [
                  _th(t, 'Average', align: TextAlign.left),
                  _th(t, row.averageMark(subjects).toStringAsFixed(0)),
                  _th(t, row.averageGrade(subjects, data.scale)),
                  _th(t, ''),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _chart(AppTokens t, List<PerformanceSubject> subjects) {
    if (subjects.isEmpty) return const SizedBox.shrink();
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 240,
            child: BarChart(
              BarChartData(
                alignment: BarChartAlignment.spaceAround,
                maxY: 100,
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  getDrawingHorizontalLine: (_) =>
                      FlLine(color: t.border, strokeWidth: 0.5),
                ),
                borderData: FlBorderData(
                  border: Border.all(color: t.border, width: 0.5),
                ),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(),
                  rightTitles: const AxisTitles(),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      interval: 25,
                      reservedSize: 30,
                      getTitlesWidget: (value, _) => Text(
                        value.toStringAsFixed(0),
                        style: TextStyle(fontSize: 10, color: t.gray),
                      ),
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 34,
                      getTitlesWidget: (value, _) {
                        final i = value.toInt();
                        if (i < 0 || i >= subjects.length) {
                          return const SizedBox.shrink();
                        }
                        return Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            _abbreviate(subjects[i].subjectName),
                            style: TextStyle(fontSize: 9, color: t.gray),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                barGroups: [
                  for (var i = 0; i < subjects.length; i++)
                    BarChartGroupData(
                      x: i,
                      barRods: [
                        BarChartRodData(
                          toY: row.percentFor(subjects[i]) ?? 0,
                          color: t.royal,
                          width: 8,
                          borderRadius: BorderRadius.circular(2),
                        ),
                        BarChartRodData(
                          toY: data.subjectAveragePercent(subjects[i]) ?? 0,
                          color: t.red,
                          width: 8,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 18,
            children: [
              _swatch(t, row.studentName, t.royal),
              _swatch(t, 'Class Average', t.red),
            ],
          ),
        ],
      ),
    );
  }

  Widget _attendance(AppTokens t) => AppCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'ATTENDANCE',
          style: TextStyle(
            fontSize: 11,
            letterSpacing: 0.8,
            fontWeight: FontWeight.w700,
            color: t.gray,
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 32,
          runSpacing: 10,
          children: [
            _kv(
              t,
              data.period.isMonthly ? data.period.label : 'This period',
              '${data.schoolDaysInPeriod} days · '
                  '${row.absentDaysInPeriod} absent',
            ),
            _kv(
              t,
              'Term',
              '${data.schoolDaysInTerm} days · ${row.absentDaysInTerm} absent',
            ),
          ],
        ),
      ],
    ),
  );

  static String _mark(double? value) =>
      value == null ? '' : value.toStringAsFixed(0);

  /// Subject names are far wider than a bar; the axis takes the first word.
  static String _abbreviate(String name) {
    final first = name.split(' ').first;
    return first.length <= 8 ? first : first.substring(0, 8);
  }

  Widget _swatch(AppTokens t, String label, Color color) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(width: 11, height: 11, color: color),
      const SizedBox(width: 6),
      Text(label, style: TextStyle(fontSize: 11.5, color: t.gray)),
    ],
  );

  Widget _kv(AppTokens t, String k, String v) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(
        k.toUpperCase(),
        style: TextStyle(
          fontSize: 10,
          letterSpacing: 0.8,
          fontWeight: FontWeight.w700,
          color: t.gray,
        ),
      ),
      const SizedBox(height: 2),
      Text(
        v,
        style: TextStyle(
          fontSize: 13.5,
          fontWeight: FontWeight.w600,
          color: t.text,
        ),
      ),
    ],
  );

  Widget _th(AppTokens t, String text, {TextAlign align = TextAlign.center}) =>
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
        child: Text(
          text,
          textAlign: align,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: t.text,
          ),
        ),
      );

  Widget _td(AppTokens t, String text, {TextAlign align = TextAlign.center}) =>
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
        child: Text(
          text,
          textAlign: align,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: 12.5, color: t.text),
        ),
      );
}
