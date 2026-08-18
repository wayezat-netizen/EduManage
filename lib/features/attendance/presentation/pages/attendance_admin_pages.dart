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

/// Placeholder sections until Reports wires into the real school_setup
/// Section data — classes aren't linked to a section yet on this entity.
const _sectionOptions = <String>['A', 'B', 'C'];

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

  List<StudentAttendance>? _rows;
  var _loading = false;
  var _hasRun = false;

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

  Future<void> _createReport() async {
    if (_classId == null && _studentId == null) return;
    setState(() => _loading = true);

    List<StudentAttendance> rows = const <StudentAttendance>[];
    if (_classId != null) {
      final result = await ref
          .read(attendanceRepositoryProvider)
          .rosterForClass(classId: _classId!, date: _date);
      rows = result.getOrElse((_) => const <StudentAttendance>[]);
    }
    if (_studentId != null) {
      rows = rows.where((r) => r.studentId == _studentId).toList();
    }

    if (!mounted) return;
    setState(() {
      _rows = rows;
      _loading = false;
      _hasRun = true;
    });
  }

  int _count(String status) =>
      _rows?.where((r) => r.status == status).length ?? 0;

  @override
  Widget build(BuildContext context) {
    final classesAsync = ref.watch(teacherClassesProvider);
    final classes = classesAsync.valueOrNull ?? const <ClassInfo>[];
    final filteredByType = _classType == null
        ? classes
        : classes.where((c) => c.curriculumType == _classType).toList();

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
                            initialValue: _section,
                            isExpanded: true,
                            decoration: const InputDecoration(
                              labelText: 'Section',
                              border: OutlineInputBorder(),
                              isDense: true,
                            ),
                            items: [
                              const DropdownMenuItem(value: null, child: Text('All sections')),
                              for (final s in _sectionOptions)
                                DropdownMenuItem(value: s, child: Text('Section $s')),
                            ],
                            onChanged: (v) => setState(() => _section = v),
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
                            onChanged: (v) => setState(() {
                              _classType = v;
                              if (_classId != null &&
                                  !filteredByType.any((c) => c.id == _classId)) {
                                _classId = null;
                                _studentId = null;
                              }
                            }),
                          ),
                        ),
                        SizedBox(
                          width: 220,
                          child: classesAsync.maybeWhen(
                            data: (_) => DropdownButtonFormField<String>(
                              initialValue: _classId,
                              isExpanded: true,
                              decoration: const InputDecoration(
                                labelText: 'Class',
                                border: OutlineInputBorder(),
                                isDense: true,
                              ),
                              items: [
                                const DropdownMenuItem(value: null, child: Text('All classes')),
                                for (final c in filteredByType)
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
                          child: _classId == null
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
                                  future: ref
                                      .read(attendanceRepositoryProvider)
                                      .rosterForClass(classId: _classId!, date: _date),
                                  builder: (context, snap) {
                                    if (!snap.hasData) return const LinearProgressIndicator();
                                    final list = snap.data!
                                        .getOrElse((_) => const <StudentAttendance>[]);
                                    return DropdownButtonFormField<String>(
                                      initialValue: _studentId,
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
                        onPressed:
                            (_classId == null && _studentId == null) ? null : _createReport,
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
                2 => _sectionWiseTab(filteredByType),
                _ => _overviewTab(),
              },
          ],
        ],
      ),
    );
  }

  Widget _overviewTab() {
    final rows = _rows ?? const <StudentAttendance>[];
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
          AppDataTable<StudentAttendance>(
            rows: rows,
            columns: [
              AppColumn(label: 'Roll', cell: (r) => ValueCell(r.rollNo)),
              AppColumn(
                label: 'Student',
                cell: (r) => NameCell(r.studentName, icon: Icons.person_outline_rounded),
                fill: true,
              ),
              AppColumn(label: 'Status', cell: (r) => StatusBadge.forStatus(r.status)),
              AppColumn(label: 'Remarks', cell: (r) => ValueCell(r.remarks)),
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
    final rows = _rows ?? const <StudentAttendance>[];
    final studentName = rows.isNotEmpty ? rows.first.studentName : _studentId!;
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
          AppDataTable<StudentAttendance>(
            rows: rows,
            columns: [
              AppColumn(
                label: 'Date',
                cell: (r) => ValueCell('${_date.day}/${_date.month}/${_date.year}'),
              ),
              AppColumn(label: 'Status', cell: (r) => StatusBadge.forStatus(r.status)),
              AppColumn(label: 'Remarks', cell: (r) => ValueCell(r.remarks), fill: true),
            ],
          ),
      ],
    );
  }

  Widget _sectionWiseTab(List<ClassInfo> classes) {
    if (classes.isEmpty) {
      return const EmptyState(icon: Icons.class_outlined, title: 'No classes match this class type');
    }
    return FutureBuilder<List<_ClassSummary>>(
      future: _loadSummaries(classes),
      builder: (context, snap) {
        if (!snap.hasData) return const Center(child: CircularProgressIndicator());
        return AppDataTable<_ClassSummary>(
          rows: snap.data!,
          columns: [
            AppColumn(label: 'Class', cell: (s) => NameCell(s.className, icon: Icons.class_rounded), fill: true),
            AppColumn(label: 'Students', numeric: true, cell: (s) => CountCell(s.total)),
            AppColumn(label: 'Present', numeric: true, cell: (s) => CountCell(s.present)),
            AppColumn(label: 'Absent', numeric: true, cell: (s) => CountCell(s.absent)),
            AppColumn(label: 'Late', numeric: true, cell: (s) => CountCell(s.late)),
            AppColumn(label: 'Leave', numeric: true, cell: (s) => CountCell(s.leave)),
          ],
        );
      },
    );
  }

  Future<List<_ClassSummary>> _loadSummaries(List<ClassInfo> classes) async {
    final repo = ref.read(attendanceRepositoryProvider);
    final summaries = <_ClassSummary>[];
    for (final c in classes) {
      final result = await repo.rosterForClass(classId: c.id, date: _date);
      final list = result.getOrElse((_) => const <StudentAttendance>[]);
      summaries.add(_ClassSummary(
        className: c.name,
        total: list.length,
        present: list.where((r) => r.status == AttendanceStatus.present).length,
        absent: list.where((r) => r.status == AttendanceStatus.absent).length,
        late: list.where((r) => r.status == AttendanceStatus.late).length,
        leave: list.where((r) => r.status == AttendanceStatus.leave).length,
      ));
    }
    return summaries;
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