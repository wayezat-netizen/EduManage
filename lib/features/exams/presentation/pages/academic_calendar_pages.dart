/// Academic Year & Terms management (audit §B.3). Terms are school-wide and gate
/// the exam pipeline; these pages let an admin define the years/terms that the
/// "Start Term Examination" flow then references.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/widgets.dart';
import '../../domain/entities/academic_calendar.dart';
import '../controllers/exam_providers.dart';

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
            AppColumn(
              label: 'Year',
              cell: (y) => NameCell(y.label, icon: Icons.event_rounded),
            ),
            AppColumn(label: 'Start', cell: (y) => DateCell(y.startDate)),
            AppColumn(label: 'End', cell: (y) => DateCell(y.endDate)),
            AppColumn(
              label: 'Current',
              // The old bare tick had no counterpart on the other rows, so a
              // year's status only read as "current" or as nothing at all.
              cell: (y) => y.current
                  ? const StatusBadge('Current', tone: BadgeTone.success)
                  : const StatusBadge('Past', tone: BadgeTone.neutral),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _add(BuildContext context, WidgetRef ref) async {
    final now = DateTime.now();
    await AppFormPage.push(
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
              AppColumn(
                label: 'Term',
                cell: (t) => NameCell(t.name, icon: Icons.date_range_rounded),
              ),
              AppColumn(
                label: 'Academic Year',
                cell: (t) =>
                    TagCell(yearLabels[t.academicYearId] ?? t.academicYearId),
              ),
              AppColumn(label: 'Start', cell: (t) => DateCell(t.startDate)),
              AppColumn(label: 'End', cell: (t) => DateCell(t.endDate)),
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
    await AppFormPage.push(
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
