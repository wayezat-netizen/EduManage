/// Mark Attendance — Saba's flagship teacher flow (build_plan §4B): pick a class
/// + date, set Present / Absent / Leave per student (optimistic), "mark all
/// present" shortcut, then bulk-save. Renders loading / empty / error states.
///
/// Shared screen: the write side lives here; the Student module reads the same
/// `attendance` table (read-only) via RLS.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/widgets.dart';
import '../../domain/entities/student_attendance.dart';
import '../controllers/attendance_providers.dart';
import '../controllers/mark_attendance_controller.dart';

final _dateFmt = DateFormat('EEE, d MMM yyyy');

class MarkAttendancePage extends ConsumerStatefulWidget {
  const MarkAttendancePage({super.key});

  @override
  ConsumerState<MarkAttendancePage> createState() => _MarkAttendancePageState();
}

class _MarkAttendancePageState extends ConsumerState<MarkAttendancePage> {
  bool _saving = false;

  Future<void> _save() async {
    setState(() => _saving = true);
    final result = await ref
        .read(markAttendanceControllerProvider.notifier)
        .save();
    if (!mounted) return;
    setState(() => _saving = false);
    result.match(
      (failure) => _snack(failure.message, error: true),
      (_) => _snack('Attendance saved.'),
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

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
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
            'Select a class and record today’s attendance.',
            style: TextStyle(color: t.gray),
          ),
          const SizedBox(height: 20),
          _Controls(
            classesAsync: classesAsync,
            selectedClass: selectedClass,
            selectedGroup: ref.watch(selectedGroupProvider),
            date: date,
            saving: _saving,
            canSave:
                selectedClass != null &&
                (roster.valueOrNull?.isNotEmpty ?? false),
            onClassChanged: (id) =>
                ref.read(selectedClassProvider.notifier).state = id,
            onGroupChanged: (g) => ref.read(selectedGroupProvider.notifier).state = g,
            onPickDate: _pickDate,
            onMarkAllPresent: () => ref
                .read(markAttendanceControllerProvider.notifier)
                .markAll(AttendanceStatus.present),
            onSave: _save,
          ),
          const SizedBox(height: 20),
          if (selectedClass == null)
            const EmptyState(
              icon: Icons.event_note_rounded,
              title: 'Pick a class to begin',
              message: 'Choose one of your classes to load its roster.',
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
}

class _Controls extends StatelessWidget {
  const _Controls({
    required this.classesAsync,
    required this.selectedClass,
    required this.selectedGroup,
    required this.date,
    required this.saving,
    required this.canSave,
    required this.onClassChanged,
    required this.onGroupChanged,
    required this.onPickDate,
    required this.onMarkAllPresent,
    required this.onSave,
  });

  final AsyncValue<List<dynamic>> classesAsync;
  final String? selectedClass;
  final String? selectedGroup;
  final DateTime date;
  final bool saving;
  final bool canSave;
  final ValueChanged<String?> onClassChanged;
  final ValueChanged<String?> onGroupChanged;
  final VoidCallback onPickDate;
  final VoidCallback onMarkAllPresent;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return AppCard(
      child: Wrap(
        spacing: 16,
        runSpacing: 12,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          // Group / curriculum selector (e.g. SSC, HSSC, Junior)
          SizedBox(
            width: 180,
            child: DropdownButtonFormField<String>(
              initialValue: selectedGroup,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Group', isDense: true),
              items: [
                DropdownMenuItem(value: null, child: const Text('All')),
                DropdownMenuItem(value: 'junior', child: const Text('Junior')),
                DropdownMenuItem(value: 'middle', child: const Text('Middle')),
                DropdownMenuItem(value: 'board', child: const Text('Board / SSC')),
                DropdownMenuItem(value: 'cambridge', child: const Text('Cambridge')),
              ],
              onChanged: onGroupChanged,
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
                return DropdownButtonFormField<String>(
                  initialValue: selectedClass,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Class',
                    isDense: true,
                  ),
                  hint: const Text('Select class'),
                  items: [
                    for (final c in filtered)
                      DropdownMenuItem(
                        value: (c as dynamic).id as String,
                        child: Text((c as dynamic).name as String),
                      ),
                  ],
                  onChanged: onClassChanged,
                );
              },
            ),
          ),
          OutlinedButton.icon(
            onPressed: onPickDate,
            icon: const Icon(Icons.calendar_today_rounded, size: 18),
            label: Text(_dateFmt.format(date)),
          ),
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
              // Free-text Remarks box (audit §6): captured per student
              // alongside the status.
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

/// Present / Absent / Late / Leave segmented selector, colored from
/// [AppTokens]. Four states per the audit (§6).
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
