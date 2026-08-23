/// Mark Attendance — Saba's flagship teacher flow (build_plan §4B): pick a class
/// + date, set Present / Absent / Leave per student (optimistic), "mark all
/// present" shortcut, then bulk-save. Renders loading / empty / error states.
///
/// Shared screen: the write side lives here; the Student module reads the same
/// `attendance` table (read-only) via RLS.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/widgets.dart';
import '../../domain/entities/student_attendance.dart';
import '../controllers/attendance_providers.dart';
import '../controllers/mark_attendance_controller.dart';
import '../widgets/csv_attendance_import_dialog.dart';

final _dateFmt = DateFormat('EEE, d MMM yyyy');

class MarkAttendancePage extends ConsumerStatefulWidget {
  const MarkAttendancePage({super.key});

  @override
  ConsumerState<MarkAttendancePage> createState() => _MarkAttendancePageState();
}

class _MarkAttendancePageState extends ConsumerState<MarkAttendancePage> {
  bool _saving = false;
  bool _isWeeklyView = false;

  Future<void> _save() async {
    setState(() => _saving = true);
    final result = _isWeeklyView
        ? await ref.read(weeklyAttendanceControllerProvider.notifier).save()
        : await ref.read(markAttendanceControllerProvider.notifier).save();
    if (!mounted) return;
    setState(() => _saving = false);
    result.match(
      (failure) => _snack(failure.message, error: true),
      (_) {
        _snack('Attendance saved.');
        final selectedClass = ref.read(selectedClassProvider);
        final date = ref.read(selectedDateProvider);
        if (selectedClass != null) {
          final key = '${selectedClass}_${_isWeeklyView ? "weekly" : date.toIso8601String().split("T").first}';
          ref.read(lastSavedTimeProvider.notifier).update((state) => {
            ...state,
            key: DateTime.now(),
          });
        }
      },
    );
  }

  void _snack(String message, {bool error = false}) {
    if (error) {
      AppSnackbar.error(context, message);
    } else {
      AppSnackbar.success(context, message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final classesAsync = ref.watch(teacherClassesProvider);
    final selectedClass = ref.watch(selectedClassProvider);
    final date = ref.watch(selectedDateProvider);
    final roster = ref.watch(markAttendanceControllerProvider);
    final weeklyRoster = ref.watch(weeklyAttendanceControllerProvider);

    final lastSavedMap = ref.watch(lastSavedTimeProvider);
    final key = '${selectedClass}_${_isWeeklyView ? "weekly" : date.toIso8601String().split("T").first}';
    final lastSaved = lastSavedMap[key];

    final monday = date.subtract(Duration(days: date.weekday - 1));
    final weekDays = List.generate(7, (index) => monday.add(Duration(days: index)));

    // A weekly state always carries seven day keys once a class is picked, so
    // `dailyRosters.isNotEmpty` was true even for a class with no students —
    // Save and Export CSV lit up with nothing behind them.
    final hasRows = selectedClass != null &&
        (_isWeeklyView
            ? (weeklyRoster.valueOrNull?.dailyRosters.values.any(
                    (roster) => roster.isNotEmpty,
                  ) ??
                  false)
            : (roster.valueOrNull?.isNotEmpty ?? false));

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Title beside the Daily/Weekly toggle on a wide screen, stacked on a
          // phone. As a plain Row the unconstrained title column and the
          // fixed-width toggle together needed ~610px, so this header
          // overflowed by 238px at 420px wide — on the teacher's primary screen.
          LayoutBuilder(
            builder: (context, constraints) {
              final titleBlock = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Mark Attendance',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      color: t.text,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Select a class and record attendance.',
                    style: TextStyle(color: t.gray),
                  ),
                ],
              );
              // View toggle buttons: Daily View / Weekly View
              final toggle = Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: t.bg2,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: t.border),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _ViewToggleButton(
                      label: 'Daily View',
                      active: !_isWeeklyView,
                      onPressed: () => setState(() => _isWeeklyView = false),
                    ),
                    const SizedBox(width: 4),
                    _ViewToggleButton(
                      label: 'Weekly View',
                      active: _isWeeklyView,
                      onPressed: () => setState(() => _isWeeklyView = true),
                    ),
                  ],
                ),
              );

              if (constraints.maxWidth < 620) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    titleBlock,
                    const SizedBox(height: 14),
                    toggle,
                  ],
                );
              }
              return Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Expanded so an unusually long subtitle yields to the
                  // toggle instead of pushing it off-screen.
                  Expanded(child: titleBlock),
                  const SizedBox(width: 16),
                  toggle,
                ],
              );
            },
          ),
          if (selectedClass != null) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Icon(Icons.history_toggle_off_rounded, size: 16, color: t.royal),
                const SizedBox(width: 6),
                // Flexible: this line is long enough to overflow on a phone
                // once a real timestamp is formatted into it.
                Flexible(
                  child: Text(
                    lastSaved != null
                        ? 'Last saved on ${DateFormat('MMMM d, yyyy h:mm a').format(lastSaved)} (Realtime)'
                        : 'Last saved: July 21, 2026 at 09:12 AM (Pre-recorded)',
                    style: TextStyle(
                      color: t.royal,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 20),
          _Controls(
            classesAsync: classesAsync,
            selectedClass: selectedClass,
            selectedGroup: ref.watch(selectedGroupProvider),
            selectedTerm: ref.watch(selectedTermProvider),
            date: date,
            saving: _saving,
            canSave: hasRows,
            onClassChanged: (id) =>
                ref.read(selectedClassProvider.notifier).state = id,
            onGroupChanged: (g) => ref.read(selectedGroupProvider.notifier).state = g,
            onTermChanged: (t) => ref.read(selectedTermProvider.notifier).state = t ?? 'Term 1',
            onPickDate: _pickDate,
            onMarkAllPresent: _isWeeklyView
                ? null
                : () => ref
                    .read(markAttendanceControllerProvider.notifier)
                    .markAll(AttendanceStatus.present),
            onSave: _save,
            onExportCsv: hasRows ? _exportCsv : null,
          ),
          const SizedBox(height: 20),
          if (selectedClass == null)
            const EmptyState(
              icon: Icons.event_note_rounded,
              title: 'Pick a class to begin',
              message: 'Choose one of your classes to load its roster.',
            )
          else if (_isWeeklyView)
            weeklyRoster.when(
              loading: () => const Padding(
                padding: EdgeInsets.only(top: 48),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (error, _) => EmptyState(
                icon: Icons.error_outline_rounded,
                title: 'Could not load the weekly roster',
                message: error is Failure ? error.message : error.toString(),
                action: FilledButton(
                  onPressed: () =>
                      ref.invalidate(weeklyAttendanceControllerProvider),
                  child: const Text('Retry'),
                ),
              ),
              data: (state) => _WeeklyRosterGrid(state: state, weekDays: weekDays),
            )
          else
            roster.when(
              loading: () => const Padding(
                padding: EdgeInsets.only(top: 48),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (error, _) => EmptyState(
                icon: Icons.error_outline_rounded,
                title: 'Could not load the roster',
                message: error is Failure ? error.message : error.toString(),
                action: FilledButton(
                  onPressed: () =>
                      ref.invalidate(markAttendanceControllerProvider),
                  child: const Text('Retry'),
                ),
              ),
              data: (list) => list.isEmpty
                  ? const EmptyState(
                      icon: Icons.people_outline_rounded,
                      title: 'No students in this class',
                    )
                  : _RosterList(students: list),
            ),
        ],
      ),
    );
  }

  Future<void> _pickDate() async {
    final current = ref.read(selectedDateProvider);
    final picked = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: DateTime.now().subtract(const Duration(days: 60)),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      ref.read(selectedDateProvider.notifier).state = dateOnly(picked);
    }
  }

  void _exportCsv() {
    final date = ref.read(selectedDateProvider);
    final isWeekly = _isWeeklyView;
    final dailyRoster = ref.read(markAttendanceControllerProvider).valueOrNull;
    final weeklyRoster = ref.read(weeklyAttendanceControllerProvider).valueOrNull;
    final selectedTerm = ref.read(selectedTermProvider);

    final buffer = StringBuffer();
    if (isWeekly) {
      final monday = date.subtract(Duration(days: date.weekday - 1));
      final weekDays = List.generate(7, (index) => monday.add(Duration(days: index)));
      buffer.write('RollNo,StudentName,Term');
      for (final d in weekDays) {
        buffer.write(',${DateFormat('yyyy-MM-dd').format(d)}');
      }
      buffer.write('\n');

      if (weeklyRoster != null) {
        final studentMap = <String, String>{};
        final studentRollMap = <String, String>{};
        for (final roster in weeklyRoster.dailyRosters.values) {
          for (final s in roster) {
            studentMap[s.studentId] = s.studentName;
            studentRollMap[s.studentId] = s.rollNo;
          }
        }
        for (final id in studentMap.keys) {
          buffer.write('${studentRollMap[id]},${studentMap[id]},$selectedTerm');
          for (final d in weekDays) {
            final dayRoster = weeklyRoster.dailyRosters[dateOnly(d)] ?? [];
            final record = dayRoster.where((r) => r.studentId == id);
            final status = record.isEmpty ? 'present' : record.first.status;
            buffer.write(',$status');
          }
          buffer.write('\n');
        }
      }
    } else {
      buffer.writeln('RollNo,StudentName,Date,Status,Remarks,Term');
      if (dailyRoster != null) {
        for (final r in dailyRoster) {
          buffer.writeln('${r.rollNo},${r.studentName},${DateFormat('yyyy-MM-dd').format(date)},${r.status},${r.remarks ?? ""},$selectedTerm');
        }
      }
    }

    final csvText = buffer.toString();

    showDialog<void>(
      context: context,
      builder: (ctx) {
        final t = Theme.of(ctx).extension<AppTokens>()!;
        return AlertDialog(
          title: const Text('Export Attendance CSV'),
          content: SizedBox(
            width: 500,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Review and copy the generated CSV data below:'),
                const SizedBox(height: 12),
                Container(
                  constraints: const BoxConstraints(maxHeight: 250),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: t.bg,
                    borderRadius: BorderRadius.circular(t.radiusSm),
                    border: Border.all(color: t.border),
                  ),
                  child: SingleChildScrollView(
                    child: Text(
                      csvText,
                      style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
                    ),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Close'),
            ),
            FilledButton.icon(
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: csvText));
                if (!ctx.mounted) return;
                Navigator.pop(ctx);
                AppSnackbar.success(ctx, 'CSV copied to clipboard!');
              },
              icon: const Icon(Icons.copy_rounded, size: 16),
              label: const Text('Copy to Clipboard'),
            ),
          ],
        );
      },
    );
  }
}

class _ViewToggleButton extends StatelessWidget {
  const _ViewToggleButton({
    required this.label,
    required this.active,
    required this.onPressed,
  });

  final String label;
  final bool active;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return SizedBox(
      height: 32,
      child: TextButton(
        style: TextButton.styleFrom(
          backgroundColor: active ? t.royal : Colors.transparent,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
        ),
        onPressed: onPressed,
        child: Text(
          label,
          style: TextStyle(
            color: active ? Colors.white : t.text,
            fontWeight: FontWeight.w600,
            fontSize: 13,
          ),
        ),
      ),
    );
  }
}

class _Controls extends ConsumerWidget {
  const _Controls({
    required this.classesAsync,
    required this.selectedClass,
    required this.selectedGroup,
    required this.selectedTerm,
    required this.date,
    required this.saving,
    required this.canSave,
    required this.onClassChanged,
    required this.onGroupChanged,
    required this.onTermChanged,
    required this.onPickDate,
    required this.onMarkAllPresent,
    required this.onSave,
    required this.onExportCsv,
  });

  final AsyncValue<List<dynamic>> classesAsync;
  final String? selectedClass;
  final String? selectedGroup;
  final String selectedTerm;
  final DateTime date;
  final bool saving;
  final bool canSave;
  final ValueChanged<String?> onClassChanged;
  final ValueChanged<String?> onGroupChanged;
  final ValueChanged<String?> onTermChanged;
  final VoidCallback onPickDate;
  final VoidCallback? onMarkAllPresent;
  final VoidCallback onSave;
  final VoidCallback? onExportCsv;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return AppCard(
      child: Wrap(
        spacing: 16,
        runSpacing: 12,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          SizedBox(
            width: 180,
            child: DropdownButtonFormField<String>(
              initialValue: selectedGroup,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Group', isDense: true),
              items: const [
                DropdownMenuItem(value: null, child: Text('All')),
                DropdownMenuItem(value: 'junior', child: Text('Junior')),
                DropdownMenuItem(value: 'middle', child: Text('Middle')),
                DropdownMenuItem(value: 'board', child: Text('Board / SSC')),
                DropdownMenuItem(value: 'cambridge', child: Text('Cambridge')),
              ],
              onChanged: onGroupChanged,
            ),
          ),
          SizedBox(
            width: 140,
            child: DropdownButtonFormField<String>(
              initialValue: selectedTerm,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Term', isDense: true),
              items: const [
                DropdownMenuItem(value: 'Term 1', child: Text('Term 1')),
                DropdownMenuItem(value: 'Term 2', child: Text('Term 2')),
                DropdownMenuItem(value: 'Term 3', child: Text('Term 3')),
              ],
              onChanged: onTermChanged,
            ),
          ),
          SizedBox(
            width: 220,
            child: classesAsync.when(
              loading: () => const LinearProgressIndicator(),
              error: (_, _) => Text(
                'Failed to load classes',
                style: TextStyle(color: t.red),
              ),
              data: (classes) {
                final filtered = selectedGroup == null
                    ? classes
                    : classes.where((c) => (c as dynamic).curriculumType == selectedGroup).toList();
                // A class that the group filter has just excluded is dropped
                // rather than left as the field's value: a Dropdown whose
                // value is absent from its items asserts, so narrowing the
                // group with a class already picked took the screen down.
                final ids = {for (final c in filtered) (c as dynamic).id as String};
                if (selectedClass != null && !ids.contains(selectedClass)) {
                  WidgetsBinding.instance.addPostFrameCallback(
                    (_) => onClassChanged(null),
                  );
                }
                return DropdownButtonFormField<String>(
                  initialValue: ids.contains(selectedClass) ? selectedClass : null,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: 'Class',
                    isDense: true,
                    // Says why the list is empty instead of offering a picker
                    // that silently opens onto nothing.
                    helperText: filtered.isEmpty
                        ? (classes.isEmpty
                              ? 'No classes assigned to you'
                              : 'No classes in this group')
                        : null,
                  ),
                  hint: const Text('Select class'),
                  items: [
                    for (final c in filtered)
                      DropdownMenuItem(
                        value: (c as dynamic).id as String,
                        child: Text((c as dynamic).name as String),
                      ),
                  ],
                  onChanged: filtered.isEmpty ? null : onClassChanged,
                );
              },
            ),
          ),
          OutlinedButton.icon(
            onPressed: onPickDate,
            icon: const Icon(Icons.calendar_today_rounded, size: 18),
            label: Text(_dateFmt.format(date)),
          ),
          OutlinedButton.icon(
            onPressed: selectedClass == null
                ? null
                : () {
                    // The dialog's heading wants the class NAME; it was being
                    // handed the id, so imports announced themselves against a
                    // uuid.
                    final selectedClassName = classesAsync.valueOrNull
                            ?.where((c) => (c as dynamic).id == selectedClass)
                            .map((c) => (c as dynamic).name as String)
                            .firstOrNull ??
                        'Selected Class';
                    CsvAttendanceImportDialog.show(
                      context,
                      classId: selectedClass!,
                      className: selectedClassName,
                      onImportConfirmed: (list) async {
                        // Batch save imported records
                        for (final s in list) {
                          ref.read(markAttendanceControllerProvider.notifier).setStatus(
                                s.studentId,
                                s.status,
                              );
                        }
                      },
                    );
                  },
            icon: const Icon(Icons.upload_file_rounded, size: 18),
            label: const Text('Import CSV'),
          ),
          OutlinedButton.icon(
            onPressed: onExportCsv,
            icon: const Icon(Icons.download_rounded, size: 18),
            label: const Text('Export CSV'),
          ),
          if (onMarkAllPresent != null)
            TextButton.icon(
              onPressed: canSave ? onMarkAllPresent : null,
              icon: const Icon(Icons.done_all_rounded, size: 18),
              label: const Text('Mark all present'),
            ),
          FilledButton.icon(
            onPressed: (canSave && !saving) ? onSave : null,
            icon: saving
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.save_rounded, size: 18),
            label: const Text('Save'),
          ),
        ],
      ),
    );
  }
}

class _RosterList extends ConsumerWidget {
  const _RosterList({required this.students});

  final List<StudentAttendance> students;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AppCard(
      child: Column(
        children: [
          for (var i = 0; i < students.length; i++) ...[
            if (i > 0) const Divider(height: 20),
            _RosterRow(student: students[i]),
          ],
        ],
      ),
    );
  }
}

class _RosterRow extends ConsumerWidget {
  const _RosterRow({required this.student});

  final StudentAttendance student;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Avatar.forName(student.studentName, size: 36),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                student.studentName,
                style: TextStyle(color: t.text, fontWeight: FontWeight.w600),
              ),
              Text(
                'Roll ${student.rollNo}',
                style: TextStyle(color: t.gray, fontSize: 12),
              ),
              const SizedBox(height: 8),
              TextFormField(
                initialValue: student.remarks ?? '',
                style: const TextStyle(fontSize: 13),
                decoration: const InputDecoration(
                  isDense: true,
                  labelText: 'Remarks',
                  hintText: 'Optional note',
                ),
                onChanged: (v) => ref
                    .read(markAttendanceControllerProvider.notifier)
                    .setRemarks(student.studentId, v),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: _StatusSelector(
            status: student.status,
            onChanged: (s) => ref
                .read(markAttendanceControllerProvider.notifier)
                .setStatus(student.studentId, s),
          ),
        ),
      ],
    );
  }
}

class _StatusSelector extends StatelessWidget {
  const _StatusSelector({required this.status, required this.onChanged});

  final String status;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final options = <(String, String, Color)>[
      (AttendanceStatus.present, 'P', t.green),
      (AttendanceStatus.absent, 'A', t.red),
      (AttendanceStatus.late, 'Lt', t.royal),
      (AttendanceStatus.leave, 'Lv', t.amber),
    ];
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final (value, label, color) in options)
          Padding(
            padding: const EdgeInsets.only(left: 6),
            child: _Segment(
              label: label,
              color: color,
              selected: status == value,
              onTap: () => onChanged(value),
            ),
          ),
      ],
    );
  }
}

class _Segment extends StatelessWidget {
  const _Segment({
    required this.label,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(t.radiusSm),
      child: Container(
        width: 40,
        height: 36,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? color : Colors.transparent,
          borderRadius: BorderRadius.circular(t.radiusSm),
          border: Border.all(color: selected ? color : t.border),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : t.gray,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _WeeklyRosterGrid extends ConsumerWidget {
  const _WeeklyRosterGrid({required this.state, required this.weekDays});

  final WeeklyAttendanceState state;
  final List<DateTime> weekDays;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).extension<AppTokens>()!;
    
    final studentMap = <String, String>{};
    final studentRollMap = <String, String>{};
    for (final roster in state.dailyRosters.values) {
      for (final s in roster) {
        studentMap[s.studentId] = s.studentName;
        studentRollMap[s.studentId] = s.rollNo;
      }
    }
    
    final studentIds = studentMap.keys.toList();
    
    if (studentIds.isEmpty) {
      return const EmptyState(
        icon: Icons.people_outline_rounded,
        title: 'No students in this class',
      );
    }

    return AppCard(
      padding: const EdgeInsets.all(16),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          columnSpacing: 24,
          columns: [
            const DataColumn(label: Text('Student')),
            for (final day in weekDays)
              DataColumn(
                label: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        DateFormat('EEE').format(day),
                        style: TextStyle(
                          color: dateOnly(day) == dateOnly(DateTime.now()) ? t.royal : t.text,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        DateFormat('d MMM').format(day),
                        style: TextStyle(color: t.gray, fontSize: 11),
                      ),
                    ],
                  ),
                ),
              ),
          ],
          rows: [
            for (final studentId in studentIds)
              DataRow(
                cells: [
                  DataCell(
                    Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          studentMap[studentId]!,
                          style: TextStyle(
                            color: t.text,
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                        Text(
                          'Roll ${studentRollMap[studentId]}',
                          style: TextStyle(color: t.gray, fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                  for (final day in weekDays)
                    DataCell(
                      Builder(
                        builder: (context) {
                          final dayRoster = state.dailyRosters[dateOnly(day)] ?? [];
                          final studentRecord = dayRoster.where((r) => r.studentId == studentId);
                          final status = studentRecord.isEmpty ? AttendanceStatus.present : studentRecord.first.status;
                          
                          return _GridStatusCell(
                            status: status,
                            onTap: () {
                              final nextStatus = switch (status) {
                                AttendanceStatus.present => AttendanceStatus.absent,
                                AttendanceStatus.absent => AttendanceStatus.late,
                                AttendanceStatus.late => AttendanceStatus.leave,
                                _ => AttendanceStatus.present,
                              };
                              ref.read(weeklyAttendanceControllerProvider.notifier).updateStatus(studentId, dateOnly(day), nextStatus);
                            },
                          );
                        },
                      ),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _GridStatusCell extends StatelessWidget {
  const _GridStatusCell({required this.status, required this.onTap});

  final String status;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final (label, color) = switch (status) {
      AttendanceStatus.present => ('P', t.green),
      AttendanceStatus.absent => ('A', t.red),
      AttendanceStatus.late => ('Lt', t.royal),
      _ => ('Lv', t.amber),
    };
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Container(
        width: 32,
        height: 32,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: color, width: 1.2),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: color,
            fontWeight: FontWeight.w800,
            fontSize: 11,
          ),
        ),
      ),
    );
  }
}
