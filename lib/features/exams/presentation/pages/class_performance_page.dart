/// The class performance report — the reference site's "My Performance
/// (Monthly Class Table)" and "Term Performance (Class Table)".
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../attendance/domain/entities/class_info.dart';
import '../../../students/presentation/controllers/student_providers.dart'
    as students;
import '../../domain/entities/academic_calendar.dart';
import '../../domain/entities/report_period.dart';
import '../controllers/class_performance_providers.dart';
import '../controllers/exam_providers.dart';
import '../exam_format.dart';
import '../performance_pdf.dart';
import 'marks_entry_page.dart';
import 'student_performance_page.dart';

String _curriculumFromSectionName(String name) {
  final match = RegExp(r'(\d+)').firstMatch(name);
  final grade = match == null ? 0 : int.tryParse(match.group(1)!) ?? 0;
  if (grade <= 5) return CurriculumType.junior;
  if (grade <= 8) return CurriculumType.middle;
  if (grade <= 10) return CurriculumType.board;
  return CurriculumType.cambridge;
}

class ClassPerformancePage extends ConsumerStatefulWidget {
  const ClassPerformancePage({
    super.key,
    this.curriculumType = CurriculumType.junior,
    this.initialClassId,
    this.initialTermId,
    this.initialMonth,
  });

  final String curriculumType;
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
    if (widget.initialTermId != null && widget.initialMonth == null) {
      _monthly = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final label = curriculumLabel(widget.curriculumType);
    final termsAsync = ref.watch(termsProvider);
    // Only offer sections that actually have enrolled students. The full
    // catalogue also contains old/empty sections, which produce blank reports.
    final classesAsync = ref.watch(students.populatedClassesListProvider);

    return PageScaffold(
      title: '$label Performance Report',
      subtitle:
          'Class marks, grades and attendance for a month or a whole term.',
      icon: Icons.insights_rounded,
      child: classesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => EmptyState(
          icon: Icons.error_outline_rounded,
          title: 'Could not load classes',
          message: '$error',
        ),
        data: (classOptions) {
          final classes = [
            for (final option in classOptions)
              if (_curriculumFromSectionName(option['name'] as String) ==
                  widget.curriculumType)
                ClassInfo(
                  id: option['id'] as String,
                  name: option['name'] as String,
                  studentCount: option['studentCount'] as int,
                  curriculumType: widget.curriculumType,
                ),
          ]..sort((a, b) => a.name.compareTo(b.name));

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
                  message:
                      'Add a term to the academic calendar to report on it.',
                );
              }
              final classId = classes.any((c) => c.id == _classId)
                  ? _classId
                  : (classes.isEmpty ? null : classes.first.id);
              if (classes.isEmpty || classId == null) {
                return EmptyState(
                  icon: Icons.class_rounded,
                  title: 'No $label classes',
                  message:
                      'This curriculum has no classes to report on yet.',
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
      appBar: AppBar(
        elevation: 0,
        title: const Text('Back'),
      ),
      body: SafeArea(
        child: AsyncView<ClassPerformance>(
          value: performance,
          refresh: classPerformanceProvider(args),
          emptyIcon: Icons.insights_rounded,
          emptyTitle: 'Nothing to report',
          builder: (data) {
            return Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _header(context, data),
                  const SizedBox(height: 16),
                  Expanded(
                    child: _buildExcelGrid(context, data),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _header(BuildContext context, ClassPerformance data) {
    final theme = Theme.of(context);
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Text(
            data.period.isMonthly
                ? 'My Performance (${data.period.label})'
                : 'Term Performance (Class Table)',
            style: const TextStyle(
              fontFamily: 'Georgia',
              fontSize: 26,
              fontWeight: FontWeight.bold,
              color: Color(0xFFC62828),
              letterSpacing: 0.3,
            ),
          ),
        ),
        Row(
          children: [
            Text(
              'Class: ${data.className}',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(width: 20),
            Text(
              'Teacher: ${data.classTeacherName.isEmpty ? "—" : data.classTeacherName}',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(width: 20),
            AppButton(
              label: 'Edit',
              icon: Icons.edit_outlined,
              variant: AppButtonVariant.ghost,
              onPressed: () => Navigator.of(context).push<void>(
                appPageRoute(
                  (_) => MarksEntryPage(
                    curriculumType: curriculumType,
                    initialClassId: classId,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            AppButton(
              label: 'Print',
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

  Widget _buildExcelGrid(BuildContext context, ClassPerformance data) {
    final theme = Theme.of(context);

    final borderColor = theme.dividerColor.withValues(alpha: 0.5);
    final headerBgColor = theme.colorScheme.primary.withValues(alpha: 0.08);
    final headerTextColor = theme.colorScheme.primary;
    final rowBgColor = theme.cardColor;

    const double colRollNo = 75;
    const double colMark = 55;
    const double colGrade = 50;
    const double colAvgMark = 75;
    const double colAvgGrade = 70;
    const double colAttendance = 95;

    final totalSubjectWidth = data.subjects.length * (colMark + colGrade);
    final fixedWidth = colRollNo + colAvgMark + colAvgGrade + colAttendance;

    return LayoutBuilder(
      builder: (context, constraints) {
        final minContentWidth = fixedWidth + totalSubjectWidth + 220;
        final availableWidth = constraints.maxWidth;
        final colName = availableWidth > minContentWidth
            ? availableWidth - fixedWidth - totalSubjectWidth
            : 220.0;
        final totalTableWidth = fixedWidth + totalSubjectWidth + colName;

        return Container(
          width: double.infinity,
          decoration: BoxDecoration(
            border: Border.all(color: borderColor, width: 1.2),
            borderRadius: BorderRadius.circular(8),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Scrollbar(
              thumbVisibility: true,
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: SizedBox(
                  width: totalTableWidth,
                  child: Scrollbar(
                    thumbVisibility: true,
                    child: SingleChildScrollView(
                      scrollDirection: Axis.vertical,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // --- TIER 1 HEADER ---
                          Row(
                            children: [
                              _gridCell('', width: colRollNo, height: 40, bgColor: headerBgColor, borderColor: borderColor, textColor: headerTextColor),
                              _gridCell('', width: colName, height: 40, bgColor: headerBgColor, borderColor: borderColor, textColor: headerTextColor),
                              for (final subject in data.subjects)
                                _gridCell(
                                  subject.subjectName.toUpperCase(),
                                  width: colMark + colGrade,
                                  height: 40,
                                  bgColor: headerBgColor,
                                  borderColor: borderColor,
                                  textColor: headerTextColor,
                                  isBold: true,
                                ),
                              _gridCell('Student\nAverage', width: colAvgMark + colAvgGrade, height: 40, bgColor: headerBgColor, borderColor: borderColor, textColor: headerTextColor, isBold: true),
                              _gridCell('Attendance', width: colAttendance, height: 40, bgColor: headerBgColor, borderColor: borderColor, textColor: headerTextColor, isBold: true),
                            ],
                          ),
                          // --- TIER 2 HEADER ---
                          Row(
                            children: [
                              _gridCell('Roll No', width: colRollNo, bgColor: headerBgColor, borderColor: borderColor, textColor: headerTextColor, isBold: true),
                              _gridCell('Student Name', width: colName, bgColor: headerBgColor, borderColor: borderColor, textColor: headerTextColor, isBold: true, align: Alignment.centerLeft),
                              for (var i = 0; i < data.subjects.length; i++) ...[
                                _gridCell('Mark', width: colMark, bgColor: headerBgColor, borderColor: borderColor, textColor: headerTextColor, isBold: true),
                                _gridCell('Grade', width: colGrade, bgColor: headerBgColor, borderColor: borderColor, textColor: headerTextColor, isBold: true),
                              ],
                              _gridCell('Average\nMark', width: colAvgMark, bgColor: headerBgColor, borderColor: borderColor, textColor: headerTextColor, isBold: true),
                              _gridCell('Average\nGrade', width: colAvgGrade, bgColor: headerBgColor, borderColor: borderColor, textColor: headerTextColor, isBold: true),
                              _gridCell(data.period.isMonthly ? 'Absent Days\n(Month)' : 'Absent Days\n(Term)', width: colAttendance, bgColor: headerBgColor, borderColor: borderColor, textColor: headerTextColor, isBold: true),
                            ],
                          ),
                          // --- DATA ROWS ---
                          for (final row in data.rows)
                            InkWell(
                              onTap: () => Navigator.of(context).push<void>(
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
                              child: Row(
                                children: [
                                  _gridCell(row.rollNo.isEmpty ? '—' : row.rollNo, width: colRollNo, bgColor: rowBgColor, borderColor: borderColor, isBold: true),
                                  _gridCell(row.studentName.toUpperCase(), width: colName, bgColor: rowBgColor, borderColor: borderColor, align: Alignment.centerLeft),
                                  for (final subject in data.subjects) ...[
                                    _gridCell(
                                      row.markFor(subject.subjectId)?.toStringAsFixed(0) ?? '',
                                      width: colMark,
                                      bgColor: rowBgColor,
                                      borderColor: borderColor,
                                    ),
                                    _gridCell(
                                      row.gradeFor(subject, data.scale) ?? '',
                                      width: colGrade,
                                      bgColor: rowBgColor,
                                      borderColor: borderColor,
                                    ),
                                  ],
                                  _gridCell(
                                    row.averageMark(data.subjects).toStringAsFixed(0),
                                    width: colAvgMark,
                                    bgColor: headerBgColor.withValues(alpha: 0.04),
                                    borderColor: borderColor,
                                    isBold: true,
                                  ),
                                  _gridCell(
                                    row.averageGrade(data.subjects, data.scale),
                                    width: colAvgGrade,
                                    bgColor: headerBgColor.withValues(alpha: 0.04),
                                    borderColor: borderColor,
                                    isBold: true,
                                  ),
                                  _gridCell(
                                    (data.period.isMonthly ? row.absentDaysInPeriod : row.absentDaysInTerm).toString(),
                                    width: colAttendance,
                                    bgColor: headerBgColor.withValues(alpha: 0.04),
                                    borderColor: borderColor,
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _gridCell(
    String text, {
    required double width,
    double height = 38,
    required Color bgColor,
    required Color borderColor,
    Color? textColor,
    bool isBold = false,
    Alignment align = Alignment.center,
  }) {
    return Container(
      width: width,
      height: height,
      alignment: align,
      padding: const EdgeInsets.symmetric(horizontal: 8.0),
      decoration: BoxDecoration(
        color: bgColor,
        border: Border(
          right: BorderSide(color: borderColor, width: 1.0),
          bottom: BorderSide(color: borderColor, width: 1.0),
        ),
      ),
      child: Text(
        text,
        textAlign: align == Alignment.center ? TextAlign.center : TextAlign.left,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 12,
          fontWeight: isBold ? FontWeight.w700 : FontWeight.w400,
          color: textColor ?? Colors.black87,
          height: 1.15,
        ),
      ),
    );
  }
}
