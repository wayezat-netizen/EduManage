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

class _AttendanceReportsPageState
    extends ConsumerState<AttendanceReportsPage> {
  String? _classId;
  DateTime _date = dateOnly(DateTime.now());
  List<StudentAttendance>? _rows;
  var _loading = false;

  Future<void> _load() async {
    if (_classId == null) return;
    setState(() => _loading = true);
    final result = await ref
        .read(attendanceRepositoryProvider)
        .rosterForClass(classId: _classId!, date: _date);
    if (!mounted) return;
    setState(() {
      _rows = result.getOrElse((_) => const []);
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
              spacing: 16,
              runSpacing: 12,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SizedBox(
                  width: 240,
                  child: classes.maybeWhen(
                    data: (list) => DropdownButtonFormField<String>(
                      initialValue: _classId,
                      isExpanded: true,
                      decoration: const InputDecoration(
                          labelText: 'Class', isDense: true),
                      items: [
                        for (final ClassInfo c in list)
                          DropdownMenuItem(value: c.id, child: Text(c.name)),
                      ],
                      onChanged: (v) => setState(() => _classId = v),
                    ),
                    orElse: () => const LinearProgressIndicator(),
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
                  onPressed: _classId == null ? null : _load,
                  child: const Text('Run Report'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (_loading)
            const Center(child: Padding(
              padding: EdgeInsets.only(top: 32),
              child: CircularProgressIndicator(),
            ))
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
            AppDataTable<StudentAttendance>(
              rows: _rows!,
              columns: [
                AppColumn(label: 'Roll', cell: (r) => Text(r.rollNo)),
                AppColumn(label: 'Student', cell: (r) => Text(r.studentName)),
                AppColumn(
                  label: 'Status',
                  cell: (r) => StatusBadge.forStatus(r.status),
                ),
                AppColumn(label: 'Remarks', cell: (r) => Text(r.remarks ?? '—')),
              ],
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
              Text('$value',
                  style: const TextStyle(
                      fontSize: 24, fontWeight: FontWeight.w700)),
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

final _holidaysProvider =
    NotifierProvider<HolidaysController, List<Holiday>>(HolidaysController.new);

class HolidaysController extends Notifier<List<Holiday>> {
  @override
  List<Holiday> build() => [
        Holiday(date: DateTime(2026, 8, 14), title: 'Independence Day'),
        Holiday(date: DateTime(2026, 3, 23), title: 'Pakistan Day'),
      ];

  void add(Holiday h) => state = [...state, h]
    ..sort((a, b) => a.date.compareTo(b.date));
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
              icon: Icons.beach_access_rounded, title: 'No holidays marked')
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
    final title = TextEditingController();
    var date = DateTime.now();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: const Text('Add Holiday'),
          content: SizedBox(
            width: 320,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: title,
                  decoration: const InputDecoration(labelText: 'Occasion'),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                        child: Text(
                            'Date: ${date.day}/${date.month}/${date.year}')),
                    TextButton(
                      onPressed: () async {
                        final picked = await showDatePicker(
                          context: ctx,
                          initialDate: date,
                          firstDate: DateTime(2024),
                          lastDate: DateTime(2030),
                        );
                        if (picked != null) setLocal(() => date = picked);
                      },
                      child: const Text('Pick'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancel')),
            FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Add')),
          ],
        ),
      ),
    );
    if (ok != true || title.text.trim().isEmpty) return;
    ref.read(_holidaysProvider.notifier).add(
          Holiday(date: date, title: title.text.trim()),
        );
  }
}
