/// "Easy My Performance" — the dashboard's quick performance lookup.
///
/// Section / Class / Term / Month, then Get Result: exactly the four pickers
/// the legacy site put on its front page. It reads the same aggregate the full
/// report reads ([classPerformanceProvider]), so the summary here and the
/// class table can never disagree; "Open full report" carries the very same
/// selection into [ClassPerformancePage].
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../cmr/presentation/controllers/cmr_providers.dart'
    show cmrClassOptionsProvider;
import '../../../exams/domain/entities/academic_calendar.dart';
import '../../../exams/domain/entities/report_period.dart';
import '../../../exams/presentation/controllers/class_performance_providers.dart';
import '../../../exams/presentation/controllers/exam_providers.dart';
import '../../../exams/presentation/exam_format.dart';

/// The month dropdown's "no month" entry — the whole term.
const _wholeTerm = 'term';

/// Derive the curriculum from the grade in a roster class name.
String _curriculumFromSectionName(String name) {
  final match = RegExp(r'(\d+)').firstMatch(name);
  final grade = match == null ? 0 : int.tryParse(match.group(1)!) ?? 0;
  if (grade <= 5) return CurriculumType.junior;
  if (grade <= 8) return CurriculumType.middle;
  if (grade <= 10) return CurriculumType.board;
  return CurriculumType.cambridge;
}

class PerformanceQuickCard extends ConsumerStatefulWidget {
  const PerformanceQuickCard({super.key});

  @override
  ConsumerState<PerformanceQuickCard> createState() =>
      _PerformanceQuickCardState();
}

class _PerformanceQuickCardState extends ConsumerState<PerformanceQuickCard> {
  String _curriculum = CurriculumType.junior;
  String? _classId;
  String? _termId;

  /// Selected month, or null for the whole term.
  DateTime? _month;

  /// Set by Get Result — until then nothing is computed: the aggregation reads
  /// the whole term's register and every exam's marks, which is not work to do
  /// on every dashboard load.
  ({
    String curriculumType,
    String classId,
    String termId,
    DateTime? month,
  })? _args;

  List<({String id, String name})> _classesFor(
    List<Map<String, dynamic>> classOptions,
  ) => [
    for (final option in classOptions)
      if (_curriculumFromSectionName(option['name'] as String) == _curriculum)
        (id: option['id'] as String, name: option['name'] as String),
  ]..sort((a, b) => a.name.compareTo(b.name));

  /// The class actually in effect: the selection when it still belongs to the
  /// chosen section, otherwise that section's first class.
  String? _effectiveClassId(List<({String id, String name})> classes) {
    if (classes.isEmpty) return null;
    return classes.any((c) => c.id == _classId) ? _classId : classes.first.id;
  }

  Term? _effectiveTerm(List<Term> terms) {
    if (terms.isEmpty) return null;
    return terms.where((t) => t.id == _termId).firstOrNull ?? terms.first;
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final terms = ref.watch(termsProvider);
    // Match CMR's class source. The previous "populated only" filter could
    // return no options when roster and class IDs arrived from different
    // sources, leaving this dashboard card blank even though CMR had classes.
    final classesAsync = ref.watch(cmrClassOptionsProvider);

    return AppCard(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
      child: LayoutBuilder(
        builder: (context, c) {
          final body = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Easy My Performance',
                style: AppFont.display(
                  TextStyle(
                    color: t.text,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              ...classesAsync.when(
                loading: () => [const _RailNote('Loading classes…')],
                error: (e, _) => [const _RailNote('Could not load classes.')],
                data: (classOptions) => terms.when(
                  loading: () => [const _RailNote('Loading the calendar…')],
                  error: (e, _) => [
                    const _RailNote('Could not load the academic calendar.'),
                  ],
                  data: (list) => _pickers(list, classOptions),
                ),
              ),
              if (_args != null) ...[
                const SizedBox(height: 12),
                _Result(args: _args!, curriculum: _curriculum),
              ],
            ],
          );

          // The rail hands this card a bounded height (it is the flexible
          // member of the one-screen layout). Four pickers plus a result can
          // outgrow a short window, so scroll inside rather than overflow.
          return c.maxHeight.isFinite
              ? SingleChildScrollView(
                  physics: const ClampingScrollPhysics(),
                  child: body,
                )
              : body;
        },
      ),
    );
  }

  List<Widget> _pickers(
    List<Term> terms,
    List<Map<String, dynamic>> classOptions,
  ) {
    final term = _effectiveTerm(terms);
    final classes = _classesFor(classOptions);
    final classId = _effectiveClassId(classes);
    if (term == null) {
      return const [_RailNote('No terms defined in the academic calendar.')];
    }
    if (classId == null) {
      return const [_RailNote('This section has no classes yet.')];
    }

    final months = ReportPeriod.term(term).monthsInTerm;
    final monthValue = months.any(_sameMonth) ? _monthKey(_month!) : _wholeTerm;

    return [
      Row(
        children: [
          Expanded(
            child: AppDropdownField<String>(
              label: 'Section',
              value: _curriculum,
              items: [
                for (final c in const [
                  CurriculumType.junior,
                  CurriculumType.middle,
                  CurriculumType.board,
                  CurriculumType.cambridge,
                ])
                  (c, curriculumLabel(c)),
              ],
              onChanged: (v) => setState(() {
                _curriculum = v ?? _curriculum;
                _classId = null;
                _args = null;
              }),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: AppDropdownField<String>(
              label: 'Class',
              value: classId,
              items: [for (final c in classes) (c.id, c.name)],
              onChanged: (v) => setState(() {
                _classId = v;
                _args = null;
              }),
            ),
          ),
        ],
      ),
      const SizedBox(height: 8),
      Row(
        children: [
          Expanded(
            child: AppDropdownField<String>(
              label: 'Term',
              value: term.id,
              items: [for (final t in terms) (t.id, t.name)],
              onChanged: (v) => setState(() {
                _termId = v;
                _month = null;
                _args = null;
              }),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: AppDropdownField<String>(
              label: 'Month',
              value: monthValue,
              items: [
                (_wholeTerm, 'Whole Term'),
                for (final m in months)
                  (_monthKey(m), ReportPeriod.monthName(m)),
              ],
              onChanged: (v) => setState(() {
                _month = v == null || v == _wholeTerm ? null : _monthFromKey(v);
                _args = null;
              }),
            ),
          ),
        ],
      ),
      const SizedBox(height: 10),
      SizedBox(
        width: double.infinity,
        child: FilledButton.icon(
          // The dashboard control is a quick route into the actual sheet —
          // it must not leave the result hidden below the fixed-height card.
          onPressed: () => context.go(
            _performanceReportRoute((
              curriculumType: _curriculum,
              classId: classId,
              termId: term.id,
              month: _month,
            )),
          ),
          icon: const Icon(Icons.insights_rounded, size: 18),
          label: const Text('Get Result'),
        ),
      ),
      const SizedBox(height: 6),
      Center(
        child: TextButton.icon(
          onPressed: () => context.go('/admin/cmr'),
          icon: const Icon(Icons.fact_check_outlined, size: 16),
          label: const Text('Open Class Management Report'),
        ),
      ),
    ];
  }

  bool _sameMonth(DateTime m) =>
      _month != null && m.year == _month!.year && m.month == _month!.month;
}

/// `2026-08` — the month dropdown's value, and the query parameter the full
/// report is opened with.
String _monthKey(DateTime m) =>
    '${m.year}-${m.month.toString().padLeft(2, '0')}';

DateTime? _monthFromKey(String key) {
  final parts = key.split('-');
  if (parts.length != 2) return null;
  final year = int.tryParse(parts[0]);
  final month = int.tryParse(parts[1]);
  if (year == null || month == null) return null;
  return DateTime(year, month);
}

String _performanceReportRoute(({
  String curriculumType,
  String classId,
  String termId,
  DateTime? month,
}) args) {
  final month = args.month;
  final query = {
    'class': args.classId,
    'term': args.termId,
    'month': month == null ? _wholeTerm : _monthKey(month),
  };
  final encoded = [
    for (final entry in query.entries)
      '${entry.key}=${Uri.encodeQueryComponent(entry.value)}',
  ].join('&');
  return '/admin/${args.curriculumType}-performance-report?$encoded';
}

/// The computed summary: the class's own average, its best paper, the top
/// student and the attendance the period was taken over.
class _Result extends ConsumerWidget {
  const _Result({required this.args, required this.curriculum});

  final ({
    String curriculumType,
    String classId,
    String termId,
    DateTime? month,
  }) args;
  final String curriculum;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final performance = ref.watch(classPerformanceProvider(args));

    return performance.when(
      loading: () => const Padding(
        padding: EdgeInsets.symmetric(vertical: 14),
        child: Center(
          child: SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      ),
      error: (e, _) => _RailNote('Could not compute the result. $e'),
      data: (data) {
        if (data.rows.isEmpty) {
          return const _RailNote(
            'Nobody is on this class register for the period, so there is '
            'nothing to report.',
          );
        }

        final scored = [
          for (final r in data.rows)
            if (r.marksBySubject.isNotEmpty) r,
        ];
        if (data.subjects.isEmpty || scored.isEmpty) {
          return _RailNote(
            'No marks recorded for ${data.className} in ${data.period.label}.',
          );
        }

        final percents = [
          for (final r in scored) r.averagePercent(data.subjects),
        ];
        final average = percents.reduce((a, b) => a + b) / percents.length;
        final top = scored.reduce(
          (a, b) => a.averagePercent(data.subjects) >=
                  b.averagePercent(data.subjects)
              ? a
              : b,
        );

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Divider(color: t.border, height: 1),
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        data.className,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: t.text,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        data.period.label,
                        style: TextStyle(
                          color: t.grayLt,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                _GradePill(
                  percent: average,
                  grade: data.scale.gradeFor(average),
                ),
              ],
            ),
            const SizedBox(height: 10),
            _ResultRow(
              label: 'Students reported',
              value: '${scored.length} of ${data.rows.length}',
            ),
            _ResultRow(label: 'Subjects', value: '${data.subjects.length}'),
            _ResultRow(
              label: 'Top of class',
              value: '${top.studentName} · '
                  '${top.averagePercent(data.subjects).toStringAsFixed(1)}%',
            ),
            _ResultRow(
              label: data.period.isMonthly
                  ? 'Attendance days (month)'
                  : 'Attendance days (term)',
              value: '${data.period.isMonthly ? data.schoolDaysInPeriod : data.schoolDaysInTerm}',
            ),
            const SizedBox(height: 6),
            InkWell(
              onTap: () => context.go(_reportRoute()),
              borderRadius: BorderRadius.circular(6),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    Text(
                      'Open full report',
                      style: TextStyle(
                        color: t.royal,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Icon(Icons.arrow_forward_rounded, size: 14, color: t.royal),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  String _reportRoute() => _performanceReportRoute(args);
}

class _ResultRow extends StatelessWidget {
  const _ResultRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: t.gray,
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: t.text,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GradePill extends StatelessWidget {
  const _GradePill({required this.percent, required this.grade});

  final double percent;
  final String grade;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: t.royal.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '${percent.toStringAsFixed(1)}%',
            style: TextStyle(
              color: t.royal,
              fontSize: 13,
              height: 1.1,
              fontWeight: FontWeight.w800,
            ),
          ),
          Text(
            grade,
            style: TextStyle(
              color: t.royal,
              fontSize: 10.5,
              height: 1.2,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _RailNote extends StatelessWidget {
  const _RailNote(this.message);

  final String message;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Text(
        message,
        style: TextStyle(
          color: t.grayLt,
          fontSize: 11.5,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}
