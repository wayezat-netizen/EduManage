/// Admin Attendance pages (audit §B.5): Attendance Reports (status breakdown for
/// a class + date, with Single Student and Section Wise tabs) and Holidays
/// (mark non-teaching days). "Edit Attendance" reuses the shared Mark
/// Attendance screen (it already takes a date + roster + save — exactly the
/// edit flow). All four statuses (Present/Absent/Late/Leave).
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fpdart/fpdart.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/widgets.dart';
import '../../domain/entities/class_info.dart';
import '../../domain/entities/student_attendance.dart';
import '../controllers/attendance_providers.dart';

// ── Group / class-type / section option sets ────────────────────────────────

/// Groups (SSC / HSSC / O-Level / A-Level) aren't a stored field on
/// [ClassInfo] yet — Phase-1 derives them from the class name prefix used by
/// the seed data ("SSC - IX", "O Level - A", ...). Junior/Middle classes have
/// no group (they sit outside the exam-tier system) and simply won't match
/// any group filter. Used by the Class Attendance (marking) and Edit
/// Attendance pages.
const groupOptions = <String>['SSC', 'HSSC', 'O-Level', 'A-Level'];

String? groupOf(ClassInfo c) {
  final n = c.name.toLowerCase();
  if (n.startsWith('ssc')) return 'SSC';
  if (n.startsWith('hssc')) return 'HSSC';
  if (n.startsWith('o level') || n.startsWith('o-level')) return 'O-Level';
  if (n.startsWith('a level') || n.startsWith('a-level')) return 'A-Level';
  return null;
}

const _classTypeOptions = <(String, String)>[
  ('junior', 'Junior'),
  ('middle', 'Middle'),
  ('board', 'Board / SSC'),
  ('cambridge', 'Cambridge (O/A)'),
];

/// The section letter a class name carries — "Class 9 - A (Girls)" → "A",
/// "8-B" → "B", and null for a class that has no section split at all
/// ("Class 1 (Girls)", "ECE I (Girls)").
///
/// Sections are not a field on [ClassInfo] because the roster unit IS the
/// section; its name is the only place the letter lives. Reports used to offer
/// a hardcoded A/B/C list that filtered nothing, so picking a section silently
/// changed no rows in the generated report.
String? sectionOf(ClassInfo c) =>
    _sectionPattern.firstMatch(c.name)?.group(1)?.toUpperCase();

final _sectionPattern = RegExp(r'[-–]\s*([A-Za-z])(?![A-Za-z])');

// ── Attendance Reports ───────────────────────────────────────────────────────

class AttendanceReportsPage extends ConsumerStatefulWidget {
  const AttendanceReportsPage({super.key});

  @override
  ConsumerState<AttendanceReportsPage> createState() =>
      _AttendanceReportsPageState();
}

class _AttendanceReportsPageState extends ConsumerState<AttendanceReportsPage>
    with SingleTickerProviderStateMixin {
  // Built in initState, NOT as a lazy `late final` initializer. When the page
  // was disposed without the controller ever having been read, `dispose()`
  // itself ran the initializer — and creating a Ticker needs an ancestor
  // lookup, which is illegal on a deactivated element ("Looking up a
  // deactivated widget's ancestor is unsafe").
  late final TabController _tabController;

  String? _section;
  String? _classType;
  String? _classId;
  String? _studentId;
  DateTime _date = dateOnly(DateTime.now());

  /// The generated report: each row paired with the class it came from, since
  /// an "All classes" report spans several and [StudentAttendance] does not
  /// carry its class.
  List<(String, StudentAttendance)>? _rows;
  var _loading = false;
  var _hasRun = false;

  /// How many classes the report on screen covers — drives the extra "Class"
  /// column, which is noise on a single-class report.
  var _reportClassCount = 0;

  /// Which report body is on screen. The tabs drive this rather than a
  /// TabBarView, which needs a fixed height — and a fixed height is exactly
  /// what left a short report padded with empty space and a long one scrolling
  /// inside a box while the page around it stayed still.
  var _tab = 0;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this)
      ..addListener(() {
        if (_tabController.index != _tab) {
          setState(() => _tab = _tabController.index);
        }
      });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  /// Reads the register for every class the filters left standing.
  ///
  /// "All classes" is a real choice, not a missing one: it used to leave `_classId`
  /// null, which disabled Create Report outright — so the only report an admin
  /// could ever generate was a single-class one.
  Future<void> _createReport(List<ClassInfo> classes) async {
    final targets = _classId == null
        ? classes
        : classes.where((c) => c.id == _classId).toList();
    if (targets.isEmpty) return;
    setState(() => _loading = true);

    final repository = ref.read(attendanceRepositoryProvider);
    final rows = <(String, StudentAttendance)>[];
    for (final klass in targets) {
      final result = await repository.rosterForClass(
        classId: klass.id,
        date: _date,
      );
      for (final row in result.getOrElse((_) => const <StudentAttendance>[])) {
        if (_studentId != null && row.studentId != _studentId) continue;
        rows.add((klass.name, row));
      }
    }

    if (!mounted) return;
    setState(() {
      _rows = rows;
      _reportClassCount = targets.length;
      _loading = false;
      _hasRun = true;
    });
  }

  int _count(String status) =>
      _rows?.where((r) => r.$2.status == status).length ?? 0;

  String? _rosterKey;
  Future<Either<Failure, List<StudentAttendance>>>? _rosterFuture;

  /// The roster behind the Student picker, fetched once per (class, date).
  ///
  /// A `FutureBuilder` given `repository.rosterForClass(...)` inline starts a
  /// fresh query on every rebuild — so every keystroke, tab change and filter
  /// tweak re-read the register and flashed the dropdown back to a progress
  /// bar. Memoising on the key it actually depends on fixes both.
  Future<Either<Failure, List<StudentAttendance>>> _studentOptions(
    String classId,
  ) {
    final key = '$classId|${_date.toIso8601String()}';
    if (_rosterKey != key || _rosterFuture == null) {
      _rosterKey = key;
      _rosterFuture = ref
          .read(attendanceRepositoryProvider)
          .rosterForClass(classId: classId, date: _date);
    }
    return _rosterFuture!;
  }

  @override
  Widget build(BuildContext context) {
    final classesAsync = ref.watch(teacherClassesProvider);
    final classes = classesAsync.valueOrNull ?? const <ClassInfo>[];
    final byType = _classType == null
        ? classes
        : classes.where((c) => c.curriculumType == _classType).toList();

    // Only the sections that actually exist among the classes on offer, so the
    // picker can never select a section that matches nothing.
    final sectionOptions =
        <String>{for (final c in byType) ?sectionOf(c)}.toList()..sort();
    // A filter that no longer applies is dropped rather than left showing a
    // selection the report ignores. Same for the class below it.
    final section = sectionOptions.contains(_section) ? _section : null;
    final filtered = section == null
        ? byType
        : byType.where((c) => sectionOf(c) == section).toList();
    final classId = filtered.any((c) => c.id == _classId) ? _classId : null;

    return PageScaffold(
      title: 'Attendance Reports',
      subtitle: 'Generate an attendance breakdown by class, section, or student.',
      icon: Icons.assessment_rounded,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PageSection(
            title: 'Report criteria',
            subtitle:
                'Narrow the report to a section, class type, class, or a single student.',
            child: AppCard(
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Wrap(
                      spacing: 16,
                      runSpacing: 16,
                      children: [
                        SizedBox(
                          width: 180,
                          child: DropdownButtonFormField<String>(
                            initialValue: section,
                            isExpanded: true,
                            decoration: const InputDecoration(
                              labelText: 'Section',
                              border: OutlineInputBorder(),
                              isDense: true,
                            ),
                            items: [
                              const DropdownMenuItem(value: null, child: Text('All sections')),
                              for (final s in sectionOptions)
                                DropdownMenuItem(value: s, child: Text('Section $s')),
                            ],
                            onChanged: (v) => setState(() {
                              _section = v;
                              _studentId = null;
                            }),
                          ),
                        ),
                        SizedBox(
                          width: 200,
                          child: DropdownButtonFormField<String>(
                            initialValue: _classType,
                            isExpanded: true,
                            decoration: const InputDecoration(
                              labelText: 'Class Type',
                              border: OutlineInputBorder(),
                              isDense: true,
                            ),
                            items: [
                              const DropdownMenuItem(value: null, child: Text('All class types')),
                              for (final (value, label) in _classTypeOptions)
                                DropdownMenuItem(value: value, child: Text(label)),
                            ],
                            // The class and student below are cleared outright:
                            // testing them against `filtered` here would test
                            // them against the OLD class type, since that list
                            // was built before this change was applied.
                            onChanged: (v) => setState(() {
                              _classType = v;
                              _classId = null;
                              _studentId = null;
                            }),
                          ),
                        ),
                        SizedBox(
                          width: 220,
                          child: classesAsync.maybeWhen(
                            data: (_) => DropdownButtonFormField<String>(
                              initialValue: classId,
                              isExpanded: true,
                              decoration: InputDecoration(
                                labelText: 'Class',
                                border: const OutlineInputBorder(),
                                isDense: true,
                                helperText: filtered.isEmpty
                                    ? 'No classes match these filters'
                                    : null,
                              ),
                              items: [
                                const DropdownMenuItem(value: null, child: Text('All classes')),
                                for (final c in filtered)
                                  DropdownMenuItem(value: c.id, child: Text(c.name)),
                              ],
                              onChanged: (v) => setState(() {
                                _classId = v;
                                _studentId = null;
                              }),
                            ),
                            orElse: () => const LinearProgressIndicator(),
                          ),
                        ),
                        SizedBox(
                          width: 220,
                          child: classId == null
                              ? DropdownButtonFormField<String>(
                                  items: const [],
                                  onChanged: null,
                                  decoration: const InputDecoration(
                                    labelText: 'Student (pick a class first)',
                                    border: OutlineInputBorder(),
                                    isDense: true,
                                  ),
                                )
                              : FutureBuilder<Either<Failure, List<StudentAttendance>>>(
                                  future: _studentOptions(classId),
                                  builder: (context, snap) {
                                    if (!snap.hasData) return const LinearProgressIndicator();
                                    final list = snap.data!
                                        .getOrElse((_) => const <StudentAttendance>[]);
                                    final studentId =
                                        list.any((s) => s.studentId == _studentId)
                                        ? _studentId
                                        : null;
                                    return DropdownButtonFormField<String>(
                                      initialValue: studentId,
                                      isExpanded: true,
                                      decoration: const InputDecoration(
                                        labelText: 'Student',
                                        border: OutlineInputBorder(),
                                        isDense: true,
                                      ),
                                      items: [
                                        const DropdownMenuItem(value: null, child: Text('All students')),
                                        for (final s in list)
                                          DropdownMenuItem(value: s.studentId, child: Text(s.studentName)),
                                      ],
                                      onChanged: (v) => setState(() => _studentId = v),
                                    );
                                  },
                                ),
                        ),
                        SizedBox(
                          width: 160,
                          child: OutlinedButton.icon(
                            onPressed: () async {
                              final picked = await showDatePicker(
                                context: context,
                                initialDate: _date,
                                firstDate: DateTime(2024),
                                lastDate: DateTime.now(),
                              );
                              if (picked != null) setState(() => _date = dateOnly(picked));
                            },
                            icon: const Icon(Icons.event_rounded, size: 18),
                            label: Text('${_date.day}/${_date.month}/${_date.year}'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Align(
                      alignment: Alignment.centerRight,
                      child: FilledButton.icon(
                        // Enabled whenever the filters leave at least one class
                        // to read — including "All classes", which reports on
                        // every one of them.
                        onPressed: filtered.isEmpty || _loading
                            ? null
                            : () => _createReport(filtered),
                        icon: const Icon(Icons.summarize_rounded, size: 18),
                        label: const Text('Create Report'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),
          if (!_hasRun)
            const EmptyState(
              icon: Icons.assessment_outlined,
              title: 'No report yet',
              message: 'Choose your filters above and tap "Create Report".',
            )
          else ...[
            TabBar(
              controller: _tabController,
              tabs: const [
                Tab(text: 'Overview'),
                Tab(text: 'Single Student'),
                Tab(text: 'Section Wise'),
              ],
            ),
            const SizedBox(height: 16),
            if (_loading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 48),
                child: Center(child: CircularProgressIndicator()),
              )
            else
              switch (_tab) {
                1 => _singleStudentTab(),
                2 => _sectionWiseTab(),
                _ => _overviewTab(),
              },
          ],
        ],
      ),
    );
  }

  Widget _overviewTab() {
    final rows = _rows ?? const <(String, StudentAttendance)>[];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // A one-line tally band rather than four tall KPI tiles: the report is
        // a sheet, and its totals belong on a single row above it where they
        // can be read against the rows they summarise.
        _TallyBand(
          total: rows.length,
          present: _count(AttendanceStatus.present),
          absent: _count(AttendanceStatus.absent),
          late: _count(AttendanceStatus.late),
          leave: _count(AttendanceStatus.leave),
        ),
        const SizedBox(height: 12),
        if (rows.isEmpty)
          const EmptyState(
            icon: Icons.filter_alt_off_rounded,
            title: 'No records match your filters',
          )
        else
          AppDataTable<(String, StudentAttendance)>(
            rows: rows,
            columns: [
              AppColumn(label: 'Roll', cell: (r) => ValueCell(r.$2.rollNo)),
              AppColumn(
                label: 'Student',
                cell: (r) =>
                    NameCell(r.$2.studentName, icon: Icons.person_outline_rounded),
                fill: true,
              ),
              // Only worth a column when the report spans more than one class.
              if (_reportClassCount > 1)
                AppColumn(label: 'Class', cell: (r) => TagCell(r.$1)),
              AppColumn(label: 'Status', cell: (r) => StatusBadge.forStatus(r.$2.status)),
              AppColumn(label: 'Remarks', cell: (r) => ValueCell(r.$2.remarks)),
            ],
          ),
      ],
    );
  }

  Widget _singleStudentTab() {
    if (_studentId == null) {
      return const EmptyState(
        icon: Icons.person_search_rounded,
        title: 'No student selected',
        message: 'Pick a student in the filters above to see their individual record.',
      );
    }
    final rows = _rows ?? const <(String, StudentAttendance)>[];
    final studentName = rows.isNotEmpty ? rows.first.$2.studentName : _studentId!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppCard(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: NameCell(
            studentName,
            subtitle: 'Attendance on ${_date.day}/${_date.month}/${_date.year}',
            icon: Icons.person_rounded,
          ),
        ),
        const SizedBox(height: 12),
        if (rows.isEmpty)
          const EmptyState(icon: Icons.event_busy_rounded, title: 'No record for this date')
        else
          AppDataTable<(String, StudentAttendance)>(
            rows: rows,
            columns: [
              AppColumn(
                label: 'Date',
                cell: (r) => ValueCell('${_date.day}/${_date.month}/${_date.year}'),
              ),
              AppColumn(label: 'Class', cell: (r) => TagCell(r.$1)),
              AppColumn(label: 'Status', cell: (r) => StatusBadge.forStatus(r.$2.status)),
              AppColumn(label: 'Remarks', cell: (r) => ValueCell(r.$2.remarks), fill: true),
            ],
          ),
      ],
    );
  }

  /// The same rows the Overview shows, tallied per class.
  ///
  /// Grouped from the report that was already generated rather than re-read
  /// from the repository: the old version fired one query per class from
  /// inside `FutureBuilder.future`, so simply switching to this tab (or any
  /// rebuild while on it) re-read the entire school's register, and its
  /// figures could disagree with the Overview above.
  Widget _sectionWiseTab() {
    final rows = _rows ?? const <(String, StudentAttendance)>[];
    if (rows.isEmpty) {
      return const EmptyState(
        icon: Icons.class_outlined,
        title: 'No records match your filters',
      );
    }
    final byClass = <String, List<StudentAttendance>>{};
    for (final (className, row) in rows) {
      (byClass[className] ??= []).add(row);
    }
    final summaries = [
      for (final entry in byClass.entries)
        _ClassSummary(
          className: entry.key,
          total: entry.value.length,
          present: entry.value
              .where((r) => r.status == AttendanceStatus.present)
              .length,
          absent: entry.value
              .where((r) => r.status == AttendanceStatus.absent)
              .length,
          late: entry.value.where((r) => r.status == AttendanceStatus.late).length,
          leave: entry.value
              .where((r) => r.status == AttendanceStatus.leave)
              .length,
        ),
    ]..sort((a, b) => a.className.compareTo(b.className));

    return AppDataTable<_ClassSummary>(
      rows: summaries,
      columns: [
        AppColumn(label: 'Class', cell: (s) => NameCell(s.className, icon: Icons.class_rounded), fill: true),
        AppColumn(label: 'Students', numeric: true, cell: (s) => CountCell(s.total)),
        AppColumn(label: 'Present', numeric: true, cell: (s) => CountCell(s.present)),
        AppColumn(label: 'Absent', numeric: true, cell: (s) => CountCell(s.absent)),
        AppColumn(label: 'Late', numeric: true, cell: (s) => CountCell(s.late)),
        AppColumn(label: 'Leave', numeric: true, cell: (s) => CountCell(s.leave)),
      ],
    );
  }
}

/// The report's totals as one tight band — a spreadsheet's summary row, not a
/// grid of KPI tiles. Each figure keeps the same colour its status badge uses
/// in the table below, so the band and the rows read as one sheet.
class _TallyBand extends StatelessWidget {
  const _TallyBand({
    required this.total,
    required this.present,
    required this.absent,
    required this.late,
    required this.leave,
  });

  final int total;
  final int present;
  final int absent;
  final int late;
  final int leave;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final cells = <(String, int, Color)>[
      ('Total', total, t.text),
      ('Present', present, t.green),
      ('Absent', absent, t.red),
      ('Late', late, t.amber),
      ('Leave', leave, t.royal),
    ];
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      child: Row(
        children: [
          for (var i = 0; i < cells.length; i++) ...[
            if (i > 0) Container(width: 1, height: 30, color: t.border),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      cells[i].$1.toUpperCase(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 10.5,
                        height: 1.2,
                        letterSpacing: 0.6,
                        fontWeight: FontWeight.w700,
                        color: t.grayLt,
                      ),
                    ),
                    Text(
                      '${cells[i].$2}',
                      style: TextStyle(
                        fontSize: 20,
                        height: 1.2,
                        fontWeight: FontWeight.w800,
                        color: cells[i].$3,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ClassSummary {
  const _ClassSummary({
    required this.className,
    required this.total,
    required this.present,
    required this.absent,
    required this.late,
    required this.leave,
  });
  final String className;
  final int total;
  final int present;
  final int absent;
  final int late;
  final int leave;
}

// ── Holidays ─────────────────────────────────────────────────────────────────

/// A marked school holiday (Phase-1 mock — a plain record; promoted to a freezed
/// entity + table when the Attendance backend lands in Phase 2).
class Holiday {
  const Holiday({required this.date, required this.title});
  final DateTime date;
  final String title;
}

final _holidaysProvider = NotifierProvider<HolidaysController, List<Holiday>>(
  HolidaysController.new,
);

class HolidaysController extends Notifier<List<Holiday>> {
  @override
  List<Holiday> build() => [
    Holiday(date: DateTime(2026, 8, 14), title: 'Independence Day'),
    Holiday(date: DateTime(2026, 3, 23), title: 'Pakistan Day'),
  ];

  void add(Holiday h) =>
      state = [...state, h]..sort((a, b) => a.date.compareTo(b.date));
}

class HolidaysPage extends ConsumerWidget {
  const HolidaysPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final holidays = ref.watch(_holidaysProvider);
    return PageScaffold(
      title: 'Holidays',
      subtitle: 'Non-teaching days (attendance not marked).',
      action: FilledButton.icon(
        onPressed: () => _add(context, ref),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Holiday'),
      ),
      child: holidays.isEmpty
          ? const EmptyState(
              icon: Icons.beach_access_rounded,
              title: 'No holidays marked',
            )
          : AppDataTable<Holiday>(
              rows: holidays,
              columns: [
                AppColumn(
                  label: 'Date',
                  cell: (h) =>
                      Text('${h.date.day}/${h.date.month}/${h.date.year}'),
                ),
                AppColumn(label: 'Occasion', cell: (h) => Text(h.title)),
              ],
            ),
    );
  }

  Future<void> _add(BuildContext context, WidgetRef ref) async {
    await AppFormPage.push(
      context,
      title: 'Add Holiday',
      fields: [
        const TextSpec('title', 'Occasion', required: true),
        DateSpec(
          'date',
          'Date',
          firstDate: DateTime(2024),
          lastDate: DateTime(2030),
        ),
      ],
      initialValues: {'title': '', 'date': DateTime.now()},
      submitLabel: 'Add',
      successMessage: 'Holiday added.',
      onSubmit: (values) async {
        ref
            .read(_holidaysProvider.notifier)
            .add(
              Holiday(
                date: values['date'] as DateTime,
                title: (values['title'] as String).trim(),
              ),
            );
      },
    );
  }
}