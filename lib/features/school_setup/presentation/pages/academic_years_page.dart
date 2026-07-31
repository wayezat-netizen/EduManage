import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/widgets.dart';
import '../../domain/entities/academic_year.dart';
import '../controllers/academic_year_providers.dart';
import '../controllers/term_providers.dart';


/// Academic Years — the sessions every term, exam and fee cycle is filed under.
/// Exactly one year is "current" at a time; the page leads with which one that
/// is, because it drives defaults everywhere else in the product.
class AcademicYearsPage extends ConsumerStatefulWidget {
  const AcademicYearsPage({super.key});

  @override
  ConsumerState<AcademicYearsPage> createState() => _AcademicYearsPageState();
}

class _AcademicYearsPageState extends ConsumerState<AcademicYearsPage> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final yearsAsync = ref.watch(academicYearsProvider);
    final terms = ref.watch(termsProvider).valueOrNull ?? const [];

    return PageScaffold(
      title: 'Academic Years',
      subtitle: 'Define school sessions and mark the one currently running.',
      icon: Icons.calendar_today_rounded,
      action: FilledButton.icon(
        onPressed: () => _openForm(),
        icon: const Icon(Icons.add_rounded, size: 18),
        label: const Text('Add Year'),
      ),
      child: AsyncView<List<AcademicYear>>(
        value: yearsAsync,
        refresh: academicYearsProvider,
        emptyIcon: Icons.calendar_today_outlined,
        emptyTitle: 'No academic years yet',
        emptyMessage:
            'Create a session (e.g. 2026-2027) before adding terms or exams.',
        builder: (years) {
          int termsIn(AcademicYear y) =>
              terms.where((t) => t.academicYearId == y.id).length;

          final filtered = years
              .where((y) => y.name.toLowerCase().contains(_query))
              .toList();

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _summary(years, terms.length),
              const SizedBox(height: 24),
              AppDataTable<AcademicYear>(
                  rows: filtered,
                  rowsPerPage: 12,
                  initialSortColumn: 0,
                  initialSortAscending: false,
                  emptyIcon: Icons.filter_alt_off_rounded,
                  emptyTitle: 'No matching years',
                  emptyMessage: 'No academic year matches your search.',
                  header: AppToolbar(
                    // Left-aligned search in a Wrap so it starts from the left
                    // and stays consistent with the other setup pages.
                    search: Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        SizedBox(
                          width: 320,
                          child: AppSearchField(
                            hintText: 'Search academic years…',
                            onChanged: (v) => setState(
                              () => _query = v.trim().toLowerCase(),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  columns: [
                    AppColumn(
                      label: 'Academic Year',
                      sortBy: (y) => y.name,
                      cell: (y) => NameCell(
                        y.name,
                        subtitle: y.isCurrent ? 'Active session' : null,
                        icon: Icons.calendar_today_rounded,
                      ),
                    ),
                    AppColumn(
                      label: 'Starts',
                      sortBy: (y) =>
                          y.startDate ?? DateTime.fromMillisecondsSinceEpoch(0),
                      cell: (y) => DateCell(y.startDate),
                    ),
                    AppColumn(
                      label: 'Ends',
                      sortBy: (y) =>
                          y.endDate ?? DateTime.fromMillisecondsSinceEpoch(0),
                      cell: (y) => DateCell(y.endDate),
                    ),
                    AppColumn(
                      label: 'Terms',
                      numeric: true,
                      sortBy: termsIn,
                      cell: (y) => CountCell(termsIn(y)),
                    ),
                    AppColumn(
                      label: 'Status',
                      sortBy: (y) => y.isCurrent ? 0 : 1,
                      cell: (y) => y.isCurrent
                          ? const StatusBadge('Current', tone: BadgeTone.info)
                          : const StatusBadge(
                              'Inactive',
                              tone: BadgeTone.neutral,
                            ),
                    ),
                    AppColumn(
                      label: 'Actions',
                      cell: (y) => RowActions([
                        if (!y.isCurrent)
                          RowAction(
                            icon: Icons.flag_outlined,
                            tooltip: 'Set as current year',
                            onPressed: () => _setCurrent(y),
                          ),
                        RowAction(
                          icon: Icons.edit_outlined,
                          tooltip: 'Edit year',
                          onPressed: () => _openForm(existing: y),
                        ),
                        RowAction(
                          icon: Icons.delete_outline_rounded,
                          tooltip: 'Delete year',
                          danger: true,
                          onPressed: () => _confirmDelete(y),
                        ),
                      ]),
                    ),
                  ],
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _summary(List<AcademicYear> years, int totalTerms) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final current = years.where((y) => y.isCurrent).toList();
    final now = DateTime.now();
    final upcoming = years
        .where((y) => y.startDate != null && y.startDate!.isAfter(now))
        .length;

    final cards = <Widget>[
      StatCard(
        label: 'Current Session',
        value: current.isEmpty ? '—' : current.first.name,
        icon: Icons.flag_rounded,
        tint: t.green,
        caption: current.isEmpty ? 'None marked current' : 'Active now',
      ),
      StatCard(
        label: 'Total Years',
        value: '${years.length}',
        icon: Icons.calendar_today_rounded,
        caption: 'Sessions on record',
      ),
      StatCard(
        label: 'Terms Defined',
        value: '$totalTerms',
        icon: Icons.date_range_rounded,
        tint: t.violet,
        caption: 'Across all sessions',
      ),
      StatCard(
        label: 'Upcoming',
        value: '$upcoming',
        icon: Icons.upcoming_outlined,
        tint: t.amber,
        caption: 'Yet to start',
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = 12.0;
        final width = constraints.maxWidth;

        // 4 across on wide screens, otherwise 2 per row.
        final columns = width >= 900 ? 4 : 2;

        // Subtract the gaps between columns, then divide.
        // Small epsilon avoids rounding overflow that can push a card down a row.
        final itemWidth = ((width - gap * (columns - 1)) / columns) - 0.01;

        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final card in cards)
              SizedBox(width: itemWidth, child: card),
          ],
        );
      },
    );
  }

  Future<void> _openForm({AcademicYear? existing}) async {
    final editing = existing != null;
    await AppFormPage.push(
      context,
      title: editing ? 'Edit Academic Year' : 'Add Academic Year',
      subtitle: editing
          ? 'Update the ${existing.name} session.'
          : 'Sessions group every term, exam and fee cycle.',
      icon: Icons.calendar_today_rounded,

      submitLabel: editing ? 'Save Changes' : 'Create Year',
      successMessage: editing
          ? 'Academic year updated.'
          : 'Academic year added.',
      fields: const [
        SectionHeader(
          'Session details',
          subtitle: 'Name the session and set the dates it covers.',
        ),
        TextSpec(
          'name',
          'Name',
          required: true,
          hintText: 'e.g. 2026-2027',
        ),
        FieldRow([
          DateSpec('startDate', 'Start Date'),
          DateSpec('endDate', 'End Date'),
        ]),
      ],
      initialValues: {
        'name': existing?.name ?? '',
        'startDate': existing?.startDate,
        'endDate': existing?.endDate,
      },
      onSubmit: (values) async {
        final repo = ref.read(academicYearRepositoryProvider);
        final name = (values['name'] as String).trim();
        final start = values['startDate'] as DateTime?;
        final end = values['endDate'] as DateTime?;
        if (start != null && end != null && end.isBefore(start)) {
          throw Exception('End date must be after the start date');
        }
        if (editing) {
          await repo.updateAcademicYear(
            id: existing.id,
            name: name,
            startDate: start,
            endDate: end,
          );
        } else {
          await repo.addAcademicYear(
            name: name,
            startDate: start,
            endDate: end,
          );
        }
        ref.invalidate(academicYearsProvider);
      },
    );
  }

  Future<void> _setCurrent(AcademicYear y) async {
    try {
      await ref.read(academicYearRepositoryProvider).setCurrent(y.id);
      ref.invalidate(academicYearsProvider);
      if (mounted) AppSnackbar.success(context, '${y.name} is now current.');
    } catch (e) {
      if (mounted) AppSnackbar.error(context, 'Could not update: $e');
    }
  }

  Future<void> _confirmDelete(AcademicYear y) async {
    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Delete Academic Year',
      message: 'Remove "${y.name}"? This cannot be undone.',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!confirmed) return;

    try {
      await ref.read(academicYearRepositoryProvider).deleteAcademicYear(y.id);
      ref.invalidate(academicYearsProvider);
      if (mounted) AppSnackbar.success(context, 'Academic year deleted.');
    } catch (e) {
      if (mounted) AppSnackbar.error(context, 'Could not delete: $e');
    }
  }
}