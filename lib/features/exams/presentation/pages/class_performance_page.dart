/// The class performance report — the reference site's "My Performance
/// (Monthly Class Table)" and "Term Performance (Class Table)".
///
/// One screen, because the two sheets differ only in the period they cover:
/// switching to Term widens the window and drops the per-month attendance
/// column. Clicking a row opens that student's own sheet.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../attendance/data/repositories/mock/mock_attendance_data.dart'
    as roster;
import '../../../attendance/domain/entities/class_info.dart';
import '../../domain/entities/academic_calendar.dart';
import '../../domain/entities/report_period.dart';
import '../controllers/class_performance_providers.dart';
import '../controllers/exam_providers.dart';
import '../exam_format.dart';
import '../performance_pdf.dart';
import '../widgets/performance_grid.dart';
import 'marks_entry_page.dart';
import 'student_performance_page.dart';

class ClassPerformancePage extends ConsumerStatefulWidget {
  const ClassPerformancePage({
    super.key,
    this.curriculumType = CurriculumType.junior,
    this.initialClassId,
    this.initialTermId,
    this.initialMonth,
  });

  final String curriculumType;

  /// Opened with a selection already made — the dashboard's Easy My
  /// Performance card hands its pickers over so the report lands on the
  /// same sheet the summary described. A null [initialMonth] alongside a
  /// non-null [initialTermId] means the whole term.
  final String? initialClassId;
  final String? initialTermId;
  final DateTime? initialMonth;

  @override
  ConsumerState<ClassPerformancePage> createState() =>
      _ClassPerformancePageState();
}

class _ClassPerformancePageState extends ConsumerState<ClassPerformancePage> {
  String? _classId;
  String? _termId;
  DateTime? _month;
  bool _monthly = true;

  @override
  void initState() {
    super.initState();
    _classId = widget.initialClassId;
    _termId = widget.initialTermId;
    _month = widget.initialMonth;
    // A term was named but no month: show the term sheet, not the first month.
    if (widget.initialTermId != null && widget.initialMonth == null) {
      _monthly = false;
    }
  }

  List<ClassInfo> get _classes => roster.seedClasses
      .where((c) => c.curriculumType == widget.curriculumType)
      .toList();

  @override
  Widget build(BuildContext context) {
    final label = curriculumLabel(widget.curriculumType);
    final termsAsync = ref.watch(termsProvider);
    final classes = _classes;

    // The State survives a switch between curricula, so a class held from the
    // previous one must not leak into this report.
    final classId = classes.any((c) => c.id == _classId)
        ? _classId
        : (classes.isEmpty ? null : classes.first.id);

    return PageScaffold(
      title: '$label Performance Report',
      subtitle:
          'Class marks, grades and attendance for a month or a whole term.',
      icon: Icons.insights_rounded,
      child: termsAsync.when(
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
              message: 'Add a term to the academic calendar to report on it.',
            );
          }
          if (classes.isEmpty || classId == null) {
            return EmptyState(
              icon: Icons.class_rounded,
              title: 'No $label classes',
              message: 'This curriculum has no classes to report on yet.',
            );
          }

          final term = terms.firstWhere(
            (t) => t.id == _termId,
            orElse: () => terms.first,
          );
          final months = ReportPeriod.term(term).monthsInTerm;
          final month = _monthly
              ? (months.any(_sameMonth) ? _month : months.firstOrNull)
              : null;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _pickers(classes, classId, terms, term, months, month),
              const SizedBox(height: 20),
              Align(
                alignment: Alignment.centerLeft,
                child: AppButton(
                  label: 'Open Report',
                  icon: Icons.description_outlined,
                  onPressed: () => Navigator.of(context).push<void>(
                    appPageRoute(
                      (_) => ClassPerformanceReportPage(
                        curriculumType: widget.curriculumType,
                        classId: classId,
                        termId: term.id,
                        month: month,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  bool _sameMonth(DateTime m) =>
      _month != null && m.year == _month!.year && m.month == _month!.month;

  Widget _pickers(
    List<ClassInfo> classes,
    String classId,
    List<Term> terms,
    Term term,
    List<DateTime> months,
    DateTime? month,
  ) {
    return AppCard(
      child: Wrap(
        spacing: 16,
        runSpacing: 12,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          SizedBox(
            width: 220,
            child: AppDropdownField<String>(
              label: 'Class',
              value: classId,
              items: [for (final c in classes) (c.id, c.name)],
              onChanged: (v) => setState(() => _classId = v),
            ),
          ),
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
            onSelectionChanged: (s) => setState(() => _monthly = s.first),
          ),
          if (_monthly && month != null)
            SizedBox(
              width: 180,
              child: AppDropdownField<DateTime>(
                label: 'Month',
                value: month,
                items: [
                  for (final m in months) (m, ReportPeriod.monthName(m)),
                ],
                onChanged: (v) => setState(() => _month = v),
              ),
            ),
        ],
      ),
    );
  }

}

/// The report itself, on its own page — reached from the criteria above, the
/// same way a student's sheet opens from a row. Keeps the sheet full-width and
/// printable without the pickers competing for the screen.
class ClassPerformanceReportPage extends ConsumerWidget {
  const ClassPerformanceReportPage({
    super.key,
    required this.curriculumType,
    required this.classId,
    required this.termId,
    this.month,
  });

  final String curriculumType;
  final String classId;
  final String termId;

  /// Null for the whole-term sheet.
  final DateTime? month;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final args = (
      curriculumType: curriculumType,
      classId: classId,
      termId: termId,
      month: month,
    );
    final performance = ref.watch(classPerformanceProvider(args));

    return Scaffold(
      body: SafeArea(
        child: PageScaffold(
          title: 'Performance Report',
          subtitle: 'Class marks, grades and attendance for the period.',
          icon: Icons.insights_rounded,
          child: AsyncView<ClassPerformance>(
            value: performance,
            refresh: classPerformanceProvider(args),
            emptyIcon: Icons.insights_rounded,
            emptyTitle: 'Nothing to report',
            builder: (data) {
              if (data.rows.isEmpty) {
                return const EmptyState(
                  icon: Icons.groups_rounded,
                  title: 'No students on the register',
                  message:
                      'Attendance has not been marked for this class in the '
                      'period, so there is nobody to report on.',
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _header(context, data),
                  const SizedBox(height: 12),
                  PerformanceGrid(
                    data: data,
                    onStudentTap: (row) => Navigator.of(context).push<void>(
                      appPageRoute(
                        (_) => StudentPerformancePage(
                          curriculumType: curriculumType,
                          classId: classId,
                          termId: termId,
                          month: month,
                          studentId: row.studentId,
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  /// Title and class line share the width with the actions; on a phone the
  /// lines stack rather than fighting the buttons for room.
  Widget _header(BuildContext context, ClassPerformance data) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                data.period.isMonthly
                    ? 'My Performance (Monthly Class Table) — '
                          '${data.period.label}'
                    : 'Term Performance (Class Table)',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Wrap(
                spacing: 8,
                runSpacing: 2,
                children: [
                  Text(
                    'Class: ${data.className}',
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    '·  Class Teacher: '
                    '${data.classTeacherName.isEmpty ? "—" : data.classTeacherName}',
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Wrap(
          spacing: 10,
          children: [
            // Marks are edited where they are entered — the same screen that
            // owns the roster and the save, rather than a second editor.
            AppButton(
              label: 'Edit',
              icon: Icons.edit_outlined,
              variant: AppButtonVariant.ghost,
              onPressed: () => Navigator.of(context).push<void>(
                appPageRoute(
                  (_) => MarksEntryPage(curriculumType: curriculumType),
                ),
              ),
            ),
            AppButton(
              label: 'Print Result',
              icon: Icons.print_outlined,
              variant: AppButtonVariant.ghost,
              onPressed: () => guardedAction(
                context,
                () => printClassPerformance(data),
                failureMessage: 'Could not print the result',
              ),
            ),
          ],
        ),
      ],
    );
  }
}