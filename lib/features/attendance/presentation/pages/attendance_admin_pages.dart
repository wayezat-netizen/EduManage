/// Admin Attendance pages (audit §B.5): Attendance Reports (status breakdown for
/// a class + date) and Holidays (mark non-teaching days). "Edit Attendance"
/// reuses the shared Mark Attendance screen (it already takes a date + roster +
/// save — exactly the edit flow). All four statuses (Present/Absent/Late/Leave).
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/widgets/widgets.dart';
import '../../domain/entities/class_info.dart';
import '../../domain/entities/student_attendance.dart';
import '../controllers/attendance_providers.dart';

// ── Attendance Reports ───────────────────────────────────────────────────────

class AttendanceReportsPage extends ConsumerStatefulWidget {
  const AttendanceReportsPage({super.key});

  @override
  ConsumerState<AttendanceReportsPage> createState() =>
      _AttendanceReportsPageState();
}

class _AttendanceReportsPageState extends ConsumerState<AttendanceReportsPage> {
  String? _classId;
  String? _studentId;
  String? _section;
  String? _classType;
  DateTime _date = dateOnly(DateTime.now());
  List<StudentAttendance>? _rows;
  var _loading = false;

  Future<void> _load() async {
    // Require at least a class or a student to create a meaningful report.
    if (_classId == null && _studentId == null) return;
    setState(() => _loading = true);

    List<StudentAttendance> rows = [];

    if (_classId != null) {
      final result = await ref
          .read(attendanceRepositoryProvider)
          .rosterForClass(classId: _classId!, date: _date);
      rows = result.getOrElse((_) => const []);
    }

    // If a single student is selected, filter to that student only.
    if (_studentId != null) {
      rows = rows.where((r) => r.studentId == _studentId).toList();
    }

    if (!mounted) return;
    setState(() {
      _rows = rows;
      _loading = false;
    });
  }

  int _count(String status) =>
      _rows?.where((r) => r.status == status).length ?? 0;

  @override
  Widget build(BuildContext context) {
    final classes = ref.watch(teacherClassesProvider);
    return PageScaffold(
      title: 'Attendance Reports',
      subtitle: 'Status breakdown for a class on a given day.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppCard(
            child: Wrap(
              spacing: 12,
              runSpacing: 12,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                // Section (mock) — typical sections A/B/C in many schools.
                SizedBox(
                  width: 160,
                  child: DropdownButtonFormField<String>(
                    initialValue: _section,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Section',
                      isDense: true,
                    ),
                    items: [
                      DropdownMenuItem(value: null, child: Text('All')),
                      DropdownMenuItem(value: 'A', child: Text('A')),
                      DropdownMenuItem(value: 'B', child: Text('B')),
                      DropdownMenuItem(value: 'C', child: Text('C')),
                    ],
                    onChanged: (v) => setState(() => _section = v),
                  ),
                ),

                // Class type / curriculum (Junior / Middle / Board / Cambridge)
                SizedBox(
                  width: 200,
                  child: DropdownButtonFormField<String>(
                    initialValue: _classType,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Class type',
                      isDense: true,
                    ),
                    items: [
                      DropdownMenuItem(value: null, child: Text('All')),
                      DropdownMenuItem(value: 'junior', child: Text('Junior')),
                      DropdownMenuItem(value: 'middle', child: Text('Middle')),
                      DropdownMenuItem(value: 'board', child: Text('Board / SSC')),
                      DropdownMenuItem(value: 'cambridge', child: Text('Cambridge (O/A)')),
                    ],
                    onChanged: (v) => setState(() => _classType = v),
                  ),
                ),

                // Class dropdown (filtered by selected class type)
                SizedBox(
                  width: 240,
                  child: classes.maybeWhen(
                    data: (list) {
                      final filtered = _classType == null
                          ? list
                          : list.where((c) => c.curriculumType == _classType).toList();
                      return DropdownButtonFormField<String>(
                        initialValue: _classId,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Class',
                          isDense: true,
                        ),
                        items: [
                          for (final ClassInfo c in filtered)
                            DropdownMenuItem(value: c.id, child: Text(c.name)),
                        ],
                        onChanged: (v) => setState(() => _classId = v),
                      );
                    },
                    orElse: () => const LinearProgressIndicator(),
                  ),
                ),

                // Student selector — populated when a class is chosen
                SizedBox(
                  width: 260,
                  child: _classId == null
                      ? const DropdownButtonFormField<String>(
                          items: [],
                          onChanged: null,
                          decoration: InputDecoration(labelText: 'Student (pick class first)', isDense: true),
                        )
                      : FutureBuilder(
                          future: ref.read(attendanceRepositoryProvider).rosterForClass(
                                classId: _classId!,
                                date: _date,
                              ),
                          builder: (context, snap) {
                            if (!snap.hasData) return const LinearProgressIndicator();
                            final result = snap.data as dynamic; // Either
                            final list = result.getOrElse((_) => const []);
                            return DropdownButtonFormField<String>(
                              initialValue: _studentId,
                              isExpanded: true,
                              decoration: const InputDecoration(
                                labelText: 'Student',
                                isDense: true,
                              ),
                              items: [
                                DropdownMenuItem(value: null, child: Text('All students')),
                                for (final StudentAttendance s in list)
                                  DropdownMenuItem(value: s.studentId, child: Text(s.studentName)),
                              ],
                              onChanged: (v) => setState(() => _studentId = v),
                            );
                          },
                        ),
                ),

                OutlinedButton.icon(
                  onPressed: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: _date,
                      firstDate: DateTime(2024),
                      lastDate: DateTime.now(),
                    );
                    if (picked != null) setState(() => _date = dateOnly(picked));
                  },
                  icon: const Icon(Icons.event_rounded),
                  label: Text('${_date.day}/${_date.month}/${_date.year}'),
                ),

                FilledButton(
                  onPressed: (_classId == null && _studentId == null) ? null : _load,
                  child: const Text('Create Report'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (_loading)
            const Center(
              child: Padding(
                padding: EdgeInsets.only(top: 32),
                child: CircularProgressIndicator(),
              ),
            )
          else if (_rows == null)
            const EmptyState(
              icon: Icons.summarize_rounded,
              title: 'Pick a class and run the report',
            )
          else ...[
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                _StatTile('Present', _count(AttendanceStatus.present)),
                _StatTile('Absent', _count(AttendanceStatus.absent)),
                _StatTile('Late', _count(AttendanceStatus.late)),
                _StatTile('Leave', _count(AttendanceStatus.leave)),
              ],
            ),
            const SizedBox(height: 16),

            // Main table result for the chosen scope (class or student)
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Report results', style: TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  AppDataTable<StudentAttendance>(
                    rows: _rows!,
                    columns: [
                      AppColumn(label: 'Roll', cell: (r) => Text(r.rollNo)),
                      AppColumn(label: 'Student', cell: (r) => Text(r.studentName)),
                      AppColumn(
                        label: 'Status',
                        cell: (r) => StatusBadge.forStatus(r.status),
                      ),
                      AppColumn(
                        label: 'Remarks',
                        cell: (r) => Text(r.remarks ?? '—'),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Single-student attendance report (simple demo of per-student breakdown)
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Single student attendance report', style: TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  if (_studentId == null)
                    const Text('Pick a student above to see their single-student report.')
                  else ...[
                    // For Phase-1 mock we only have the roster for the selected date; show that
                    Text('Student ID: $_studentId'),
                    const SizedBox(height: 8),
                    AppDataTable<StudentAttendance>(
                      rows: _rows!,
                      columns: [
                        AppColumn(label: 'Date', cell: (r) => Text('${_date.day}/${_date.month}/${_date.year}')),
                        AppColumn(label: 'Status', cell: (r) => StatusBadge.forStatus(r.status)),
                        AppColumn(label: 'Remarks', cell: (r) => Text(r.remarks ?? '—')),
                      ],
                    ),
                  ],
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Section-wise attendance report — groups classes by name within chosen class type
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Section-wise attendance report', style: TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  // Build a simple section-wise summary using the selected classType filter.
                  FutureBuilder<List<ClassInfo>>(
                    future: ref.read(attendanceRepositoryProvider).teacherClasses().then((e) => e.getOrElse((_) => const [])),
                    builder: (context, snap) {
                      if (!snap.hasData) return const LinearProgressIndicator();
                      final classesList = snap.data!;
                      final filtered = _classType == null
                          ? classesList
                          : classesList.where((c) => c.curriculumType == _classType).toList();

                      // For each class, show a summary (student count + present/absent from latest run)
                      return Column(
                        children: [
                          for (final c in filtered) ...[
                            ListTile(
                              title: Text(c.name),
                              subtitle: Text('${c.studentCount} students'),
                              trailing: TextButton(
                                onPressed: () async {
                                  // quick drill-down: load roster for this class and show counts
                                  final res = await ref.read(attendanceRepositoryProvider).rosterForClass(classId: c.id, date: _date);
                                  final list = res.getOrElse((_) => const []);
                                  final present = list.where((r) => r.status == AttendanceStatus.present).length;
                                  final absent = list.where((r) => r.status == AttendanceStatus.absent).length;
                                  if (!mounted) return;
                                  showDialog(
                                    context: context,
                                    builder: (ctx) => AlertDialog(
                                      title: Text('Summary — ${c.name}'),
                                      content: Text('Present: $present\nAbsent: $absent\nTotal: ${list.length}'),
                                      actions: [
                                        TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Close')),
                                      ],
                                    ),
                                  );
                                },
                                child: const Text('View'),
                              ),
                            ),
                            const Divider(height: 1),
                          ],
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile(this.label, this.value);
  final String label;
  final int value;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 150,
    child: AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 12)),
          const SizedBox(height: 4),
          Text(
            '$value',
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    ),
  );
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
