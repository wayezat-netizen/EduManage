/// Academic Year & Terms management (audit §B.3). Terms are school-wide and gate
/// the exam pipeline; these pages let an admin define the years/terms that the
/// "Start Term Examination" flow then references.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/widgets.dart';
import '../../domain/entities/academic_calendar.dart';
import '../controllers/exam_providers.dart';

String _d(DateTime d) => '${d.day}/${d.month}/${d.year}';

class AcademicYearPage extends ConsumerWidget {
  const AcademicYearPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final years = ref.watch(academicYearsProvider);
    return PageScaffold(
      title: 'Academic Year',
      subtitle: 'Define the school\'s academic years.',
      action: FilledButton.icon(
        onPressed: () => _add(context, ref),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Academic Year'),
      ),
      child: AsyncView<List<AcademicYear>>(
        value: years,
        refresh: academicYearsProvider,
        emptyIcon: Icons.calendar_today_rounded,
        emptyTitle: 'No academic years',
        builder: (list) => AppDataTable<AcademicYear>(
          rows: list,
          columns: [
            AppColumn(label: 'Year', cell: (y) => Text(y.label)),
            AppColumn(label: 'Start', cell: (y) => Text(_d(y.startDate))),
            AppColumn(label: 'End', cell: (y) => Text(_d(y.endDate))),
            AppColumn(
              label: 'Current',
              cell: (y) => y.current
                  ? const Icon(Icons.check_circle_rounded, size: 18)
                  : const SizedBox.shrink(),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _add(BuildContext context, WidgetRef ref) async {
    final label = TextEditingController();
    var start = DateTime(DateTime.now().year, 8);
    var end = DateTime(DateTime.now().year + 1, 6);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: const Text('Add Academic Year'),
          content: SizedBox(
            width: 340,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: label,
                  decoration: const InputDecoration(
                    labelText: 'Label',
                    hintText: 'e.g. 2026–2027',
                  ),
                ),
                const SizedBox(height: 8),
                _DateRow(label: 'Start', value: start, onPick: (d) => setLocal(() => start = d)),
                _DateRow(label: 'End', value: end, onPick: (d) => setLocal(() => end = d)),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Add')),
          ],
        ),
      ),
    );
    if (ok != true || label.text.trim().isEmpty) return;
    await ref
        .read(academicCalendarRepositoryProvider)
        .addYear(label: label.text.trim(), start: start, end: end);
    ref.invalidate(academicYearsProvider);
  }
}

class TermsPage extends ConsumerWidget {
  const TermsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final terms = ref.watch(termsProvider);
    final years = ref.watch(academicYearsProvider);
    return PageScaffold(
      title: 'Terms',
      subtitle: 'School-wide terms — the "Start Term Examination" gate references these.',
      action: FilledButton.icon(
        onPressed: () => _add(context, ref, years.valueOrNull ?? const []),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Term'),
      ),
      child: AsyncView<List<Term>>(
        value: terms,
        refresh: termsProvider,
        emptyIcon: Icons.date_range_rounded,
        emptyTitle: 'No terms',
        builder: (list) {
          final yearLabels = {
            for (final y in years.valueOrNull ?? const []) y.id: y.label,
          };
          return AppDataTable<Term>(
            rows: list,
            columns: [
              AppColumn(label: 'Term', cell: (t) => Text(t.name)),
              AppColumn(
                label: 'Academic Year',
                cell: (t) => Text(yearLabels[t.academicYearId] ?? t.academicYearId),
              ),
              AppColumn(label: 'Start', cell: (t) => Text(_d(t.startDate))),
              AppColumn(label: 'End', cell: (t) => Text(_d(t.endDate))),
            ],
          );
        },
      ),
    );
  }

  Future<void> _add(
    BuildContext context,
    WidgetRef ref,
    List<AcademicYear> years,
  ) async {
    if (years.isEmpty) return;
    final name = TextEditingController();
    String yearId = years.first.id;
    var start = DateTime.now();
    var end = DateTime.now().add(const Duration(days: 90));
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: const Text('Add Term'),
          content: SizedBox(
            width: 340,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: name,
                  decoration: const InputDecoration(labelText: 'Term Name'),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: yearId,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Academic Year'),
                  items: [
                    for (final y in years)
                      DropdownMenuItem(value: y.id, child: Text(y.label)),
                  ],
                  onChanged: (v) => setLocal(() => yearId = v ?? yearId),
                ),
                _DateRow(label: 'Start', value: start, onPick: (d) => setLocal(() => start = d)),
                _DateRow(label: 'End', value: end, onPick: (d) => setLocal(() => end = d)),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Add')),
          ],
        ),
      ),
    );
    if (ok != true || name.text.trim().isEmpty) return;
    await ref.read(academicCalendarRepositoryProvider).addTerm(
          academicYearId: yearId,
          name: name.text.trim(),
          start: start,
          end: end,
        );
    ref.invalidate(termsProvider);
  }
}

class _DateRow extends StatelessWidget {
  const _DateRow({required this.label, required this.value, required this.onPick});

  final String label;
  final DateTime value;
  final ValueChanged<DateTime> onPick;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: Text('$label: ${_d(value)}')),
        TextButton(
          onPressed: () async {
            final picked = await showDatePicker(
              context: context,
              initialDate: value,
              firstDate: DateTime(2020),
              lastDate: DateTime(2030),
            );
            if (picked != null) onPick(picked);
          },
          child: const Text('Pick'),
        ),
      ],
    );
  }
}
