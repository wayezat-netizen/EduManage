library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../exams/domain/entities/exam_result.dart';
import '../../../students/presentation/controllers/student_providers.dart';
import '../../domain/entities/class_performance_record.dart';
import '../controllers/class_performance_providers.dart';

/// Monthly, print-friendly class performance table. This is intentionally a
/// separate report from attendance CSV import: attendance is entered/imported
/// on its own screen; this page turns entered marks + attendance into a
/// principal-ready class table.
class ClassPerformancePage extends ConsumerStatefulWidget {
  const ClassPerformancePage({super.key});

  @override
  ConsumerState<ClassPerformancePage> createState() =>
      _ClassPerformancePageState();
}

class _ClassPerformancePageState extends ConsumerState<ClassPerformancePage> {
  String? _sectionId;
  String? _termName;
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);

  @override
  Widget build(BuildContext context) {
    final classes = ref.watch(classesListProvider);
    final students = ref.watch(studentsProvider);
    // A performance table cannot be generated for an empty section. Limiting
    // this picker to sections that actually contain an active student avoids a
    // misleading "No students found" result for catalogue-only classes.
    final populatedSectionIds = students.valueOrNull
        ?.where((student) => student.status == 'active' && student.classId != null)
        .map((student) => student.classId!)
        .toSet();
    final terms = ref.watch(classPerformanceTermsProvider);
    return PageScaffold(
      title: 'Monthly Class Performance',
      subtitle:
          'Subject-wise marks, grades, averages and compulsory attendance in one table.',
      icon: Icons.table_chart_rounded,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PageSection(
            title: 'Report filters',
            subtitle: 'Select a class, reporting month and term, then generate the table.',
            child: AppCard(
              child: Wrap(
                spacing: 14,
                runSpacing: 14,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  SizedBox(
                    width: 250,
                    child: classes.when(
                      loading: () => const LinearProgressIndicator(),
                      error: (error, _) => Text('Could not load classes: $error'),
                      data: (items) {
                        final populated = populatedSectionIds == null
                            ? items
                            : items
                                .where(
                                  (item) => populatedSectionIds.contains(
                                    item['id'],
                                  ),
                                )
                                .toList();
                        return DropdownButtonFormField<String>(
                          initialValue: populated.any(
                                  (item) => item['id'] == _sectionId,
                                )
                              ? _sectionId
                              : null,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Class / section',
                          ),
                          hint: Text(
                            populated.isEmpty
                                ? 'No classes with active students'
                                : 'Select class',
                          ),
                          items: [
                            for (final item in populated)
                              DropdownMenuItem(
                                value: item['id'] as String,
                                child: Text(item['name'] as String),
                              ),
                          ],
                          onChanged: populated.isEmpty
                              ? null
                              : (value) => setState(() => _sectionId = value),
                        );
                      },
                    ),
                  ),
                  SizedBox(
                    width: 190,
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: _month,
                          firstDate: DateTime(2020),
                          lastDate: DateTime(2035),
                          helpText: 'Select reporting month',
                        );
                        if (picked != null && mounted) {
                          setState(() => _month = DateTime(picked.year, picked.month));
                        }
                      },
                      icon: const Icon(Icons.calendar_month_rounded),
                      label: Text(_monthLabel(_month)),
                    ),
                  ),
                  SizedBox(
                    width: 190,
                    child: terms.when(
                      loading: () => const LinearProgressIndicator(),
                      error: (_, _) => const Text('Terms unavailable'),
                      data: (items) => DropdownButtonFormField<String?>(
                        initialValue: _termName,
                        isExpanded: true,
                        decoration: const InputDecoration(labelText: 'Term'),
                        items: [
                          const DropdownMenuItem<String?>(
                            value: null,
                            child: Text('All terms'),
                          ),
                          for (final item in items)
                            DropdownMenuItem<String?>(value: item, child: Text(item)),
                        ],
                        onChanged: (value) => setState(() => _termName = value),
                      ),
                    ),
                  ),
                  FilledButton.icon(
                    onPressed: _sectionId == null
                        ? null
                        : () {
                            final className = classes.valueOrNull
                                ?.where((item) => item['id'] == _sectionId)
                                .map((item) => item['name'] as String)
                                .firstOrNull;
                            Navigator.of(context).push<void>(
                              appPageRoute(
                                (_) => ClassPerformanceTablePage(
                                  sectionId: _sectionId!,
                                  sectionName: className ?? 'Class performance',
                                  month: _month,
                                  termName: _termName,
                                ),
                              ),
                            );
                          },
                    icon: const Icon(Icons.visibility_rounded),
                    label: const Text('View class table'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The table gets its own route so a large roster never competes with the
/// filters for vertical space or causes the former inline view to go blank.
class ClassPerformanceTablePage extends ConsumerWidget {
  const ClassPerformanceTablePage({
    super.key,
    required this.sectionId,
    required this.sectionName,
    required this.month,
    this.termName,
  });

  final String sectionId;
  final String sectionName;
  final DateTime month;
  final String? termName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final query = (sectionId: sectionId, month: month, termName: termName);
    final records = ref.watch(classPerformanceRecordsProvider(query));
    final t = Theme.of(context).extension<AppTokens>()!;
    return PageScaffold(
      title: 'Class Performance Table',
      subtitle: '$sectionName · ${_monthLabel(month)}',
      icon: Icons.table_chart_rounded,
      action: AppButton(
        label: 'Back to filters',
        icon: Icons.arrow_back_rounded,
        variant: AppButtonVariant.ghost,
        onPressed: () => Navigator.of(context).maybePop(),
      ),
      child: records.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => const EmptyState(
          icon: Icons.error_outline_rounded,
          title: 'Could not create class table',
          message:
              'The class-performance report could not be loaded. Check the Supabase report function and try again.',
        ),
        data: (data) => _ReportTable(
          records: data,
          month: month,
          termName: termName,
          accent: t.royal,
        ),
      ),
    );
  }
}

class _ReportTable extends StatelessWidget {
  const _ReportTable({
    required this.records,
    required this.month,
    required this.termName,
    required this.accent,
  });

  final List<ClassPerformanceRecord> records;
  final DateTime month;
  final String? termName;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final students = _StudentPerformance.fromRecords(records);
    final subjects = <String, String>{
      for (final record in records)
        if (record.subjectId.isNotEmpty) record.subjectId: record.subjectName,
    };
    if (students.isEmpty) {
      return const EmptyState(
        icon: Icons.assignment_late_outlined,
        title: 'No students found',
        message: 'Add students to the selected class first.',
      );
    }

    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 12, 12),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              runSpacing: 10,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'My Performance (Monthly Class Table) — ${_monthLabel(month)}',
                      style: TextStyle(
                        color: accent,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      termName == null ? 'All terms' : termName!,
                      style: TextStyle(color: Theme.of(context).extension<AppTokens>()!.gray),
                    ),
                  ],
                ),
                OutlinedButton.icon(
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(
                      text: _csv(students, subjects),
                    ));
                    if (context.mounted) {
                      AppSnackbar.success(context, 'CSV copied. Paste it into Excel.');
                    }
                  },
                  icon: const Icon(Icons.content_copy_rounded, size: 18),
                  label: const Text('Copy CSV for Excel'),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          LayoutBuilder(
            builder: (context, constraints) {
              const rollWidth = 76.0;
              const markWidth = 72.0;
              const gradeWidth = 68.0;
              const averageMarkWidth = 96.0;
              const averageGradeWidth = 92.0;
              const attendanceWidth = 104.0;
              final fixedWidth = rollWidth +
                  subjects.length * (markWidth + gradeWidth) +
                  averageMarkWidth +
                  averageGradeWidth +
                  attendanceWidth * 2;
              final tableWidth = (constraints.maxWidth - 24)
                  .clamp(fixedWidth + 220, double.infinity)
                  .toDouble();
              return SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.all(12),
                child: SizedBox(
                  width: tableWidth,
                  child: Table(
              columnWidths: {
                0: const FixedColumnWidth(rollWidth),
                1: const FlexColumnWidth(),
                for (var i = 0; i < subjects.length; i++) ...{
                  2 + i * 2: const FixedColumnWidth(markWidth),
                  3 + i * 2: const FixedColumnWidth(gradeWidth),
                },
                2 + subjects.length * 2: const FixedColumnWidth(averageMarkWidth),
                3 + subjects.length * 2: const FixedColumnWidth(averageGradeWidth),
                4 + subjects.length * 2: const FixedColumnWidth(attendanceWidth),
                5 + subjects.length * 2: const FixedColumnWidth(attendanceWidth),
              },
              border: TableBorder.all(color: Colors.black26, width: .7),
              children: [
                TableRow(
                  decoration: BoxDecoration(color: accent.withValues(alpha: .18)),
                  children: [
                    _head('Roll No.', rows: 2),
                    _head('Student name', rows: 2, wide: true),
                    for (final subject in subjects.values) ...[_head(subject), _head('')],
                    ...[_head('Average'), _head('')],
                    ...[_head('Attendance'), _head('')],
                  ],
                ),
                TableRow(
                  decoration: BoxDecoration(color: accent.withValues(alpha: .11)),
                  children: [
                    _blank(),
                    _blank(),
                    for (var i = 0; i < subjects.length; i++) ...[
                      _head('Mark'),
                      _head('Grade'),
                    ],
                    _head('Average mark'),
                    _head('Average grade'),
                    _head('Month\nabsences'),
                    _head('Term\nabsences'),
                  ],
                ),
                for (final student in students)
                  TableRow(
                    decoration: BoxDecoration(
                      color: students.indexOf(student).isOdd
                          ? Colors.black.withValues(alpha: .035)
                          : null,
                    ),
                    children: [
                      _cell(student.rollNo, bold: true),
                      _cell(student.name, wide: true),
                      for (final subjectId in subjects.keys) ...[
                        _cell(student.mark(subjectId)),
                        _cell(student.grade(subjectId)),
                      ],
                      _cell(student.averageMark),
                      _cell(student.averageGrade, bold: true),
                      _cell('${student.monthlyAbsentDays}'),
                      _cell('${student.termAbsentDays}'),
                    ],
                  ),
              ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _head(String text, {int rows = 1, bool wide = false}) =>
      TableCell(
        verticalAlignment: TableCellVerticalAlignment.middle,
        child: SizedBox(
          height: rows == 2 ? 76 : 48,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(7),
              child: Text(
                text,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 12.5,
                  height: 1.2,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ),
      );

  Widget _blank() => const SizedBox(height: 48);
  Widget _cell(String text, {bool bold = false, bool wide = false}) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 9),
        child: Text(text, textAlign: wide ? TextAlign.left : TextAlign.center,
            style: TextStyle(fontWeight: bold ? FontWeight.w700 : FontWeight.w400)),
      );

  String _csv(List<_StudentPerformance> students, Map<String, String> subjects) {
    String escape(String value) => '"${value.replaceAll('"', '""')}"';
    final lines = <String>[
      [
        'Roll No.', 'Student Name',
        for (final subject in subjects.values) ...['$subject Mark', '$subject Grade'],
        'Average Mark', 'Average Grade', 'Absent Days (Month)', 'Absent Days (Term)',
      ].map(escape).join(','),
      for (final student in students)
        [
          student.rollNo, student.name,
          for (final subjectId in subjects.keys) ...[student.mark(subjectId), student.grade(subjectId)],
          student.averageMark, student.averageGrade,
          '${student.monthlyAbsentDays}', '${student.termAbsentDays}',
        ].map(escape).join(','),
    ];
    return lines.join('\n');
  }
}

class _StudentPerformance {
  _StudentPerformance(this.rollNo, this.name, this.curriculumType);

  final String rollNo;
  final String name;
  final String curriculumType;
  final Map<String, List<ClassPerformanceRecord>> _scores = {};
  int monthlyAbsentDays = 0;
  int termAbsentDays = 0;

  static List<_StudentPerformance> fromRecords(List<ClassPerformanceRecord> records) {
    final grouped = <String, _StudentPerformance>{};
    for (final record in records) {
      final row = grouped.putIfAbsent(
        record.studentId,
        () => _StudentPerformance(record.rollNo, record.studentName, record.curriculumType),
      );
      row.monthlyAbsentDays = record.monthlyAbsentDays;
      row.termAbsentDays = record.termAbsentDays;
      if (record.subjectId.isNotEmpty) {
        row._scores.putIfAbsent(record.subjectId, () => []).add(record);
      }
    }
    return grouped.values.toList()..sort((a, b) => a.rollNo.compareTo(b.rollNo));
  }

  double? _percentage(String subjectId) {
    final entries = _scores[subjectId]?.where((x) => x.marksObtained != null).toList() ?? [];
    if (entries.isEmpty) return null;
    final total = entries.fold<double>(0, (sum, item) => sum + item.marksObtained! / item.maxMarks * 100);
    return total / entries.length;
  }

  String mark(String subjectId) {
    final percentage = _percentage(subjectId);
    return percentage == null ? '—' : '${percentage.toStringAsFixed(1)}%';
  }

  String grade(String subjectId) {
    final percentage = _percentage(subjectId);
    return percentage == null ? '—' : gradeFor(percentage, curriculumType);
  }

  double? get _averagePercentage {
    final values = _scores.keys.map(_percentage).whereType<double>().toList();
    if (values.isEmpty) return null;
    return values.reduce((a, b) => a + b) / values.length;
  }

  String get averageMark => _averagePercentage == null ? '—' : '${_averagePercentage!.toStringAsFixed(1)}%';
  String get averageGrade => _averagePercentage == null ? '—' : gradeFor(_averagePercentage!, curriculumType);
}

String _monthLabel(DateTime value) {
  const names = [
    'January', 'February', 'March', 'April', 'May', 'June',
    'July', 'August', 'September', 'October', 'November', 'December',
  ];
  return '${names[value.month - 1]} ${value.year}';
}
