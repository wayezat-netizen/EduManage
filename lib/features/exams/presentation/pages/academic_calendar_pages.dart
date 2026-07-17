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
    final now = DateTime.now();
    await AppFormDialog.show(
      context,
      title: 'Add Academic Year',
      fields: const [
        TextSpec('label', 'Label', required: true, hintText: 'e.g. 2026–2027'),
        FieldRow([DateSpec('start', 'Start'), DateSpec('end', 'End')]),
      ],
      initialValues: {
        'label': '',
        'start': DateTime(now.year, 8),
        'end': DateTime(now.year + 1, 6),
      },
      submitLabel: 'Add',
      successMessage: 'Academic year added.',
      onSubmit: (values) async {
        await ref
            .read(academicCalendarRepositoryProvider)
            .addYear(
              label: (values['label'] as String).trim(),
              start: values['start'] as DateTime,
              end: values['end'] as DateTime,
            );
        ref.invalidate(academicYearsProvider);
      },
    );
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
      subtitle:
          'School-wide terms — the "Start Term Examination" gate references these.',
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
                cell: (t) =>
                    Text(yearLabels[t.academicYearId] ?? t.academicYearId),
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
    final now = DateTime.now();
    await AppFormDialog.show(
      context,
      title: 'Add Term',
      fields: [
        const TextSpec('name', 'Term Name', required: true),
        DropdownSpec(
          'academicYearId',
          'Academic Year',
          required: true,
          items: [for (final y in years) (y.id, y.label)],
        ),
        const FieldRow([DateSpec('start', 'Start'), DateSpec('end', 'End')]),
      ],
      initialValues: {
        'name': '',
        'academicYearId': years.first.id,
        'start': now,
        'end': now.add(const Duration(days: 90)),
      },
      submitLabel: 'Add',
      successMessage: 'Term added.',
      onSubmit: (values) async {
        await ref
            .read(academicCalendarRepositoryProvider)
            .addTerm(
              academicYearId: values['academicYearId'] as String,
              name: (values['name'] as String).trim(),
              start: values['start'] as DateTime,
              end: values['end'] as DateTime,
            );
        ref.invalidate(termsProvider);
      },
    );
  }
}
