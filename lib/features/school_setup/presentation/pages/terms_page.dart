import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/widgets.dart';
import '../../domain/entities/term.dart';
import '../controllers/academic_year_providers.dart';
import '../controllers/term_providers.dart';

/// Terms — the reporting periods inside an academic year. Each term belongs to
/// exactly one year, so the page is filterable by year and shows which term the
/// school is currently sitting in.
class TermsPage extends ConsumerStatefulWidget {
  const TermsPage({super.key});

  @override
  ConsumerState<TermsPage> createState() => _TermsPageState();
}

class _TermsPageState extends ConsumerState<TermsPage> {
  String _query = '';
  String? _yearId;

  @override
  Widget build(BuildContext context) {
    final termsAsync = ref.watch(termsProvider);
    final years = ref.watch(academicYearsProvider).valueOrNull ?? const [];

    String yearName(Term term) {
      if (term.academicYearName case final n? when n.isNotEmpty) return n;
      for (final y in years) {
        if (y.id == term.academicYearId) return y.name;
      }
      return '';
    }

    return PageScaffold(
      title: 'Terms',
      subtitle: 'Divide each academic year into the periods you report on.',
    
      icon: Icons.date_range_rounded,
      action: FilledButton.icon(
        onPressed: () => _openForm(),
        icon: const Icon(Icons.add_rounded, size: 18),
        label: const Text('Add Term'),
      ),
      child: AsyncView<List<Term>>(
        value: termsAsync,
        refresh: termsProvider,
        emptyIcon: Icons.date_range_outlined,
        emptyTitle: 'No terms yet',
        emptyMessage:
            'Add a term (e.g. Term 1) to an academic year to start scheduling '
            'exams and reports.',
        builder: (terms) {
          final filtered = terms.where((term) {
            final haystack = '${term.name} ${yearName(term)}'.toLowerCase();
            if (!haystack.contains(_query)) return false;
            if (_yearId != null && term.academicYearId != _yearId) return false;
            return true;
          }).toList();

          // Reusable controls so the toolbar can arrange them per screen size.
          final searchField = AppSearchField(
            hintText: 'Search terms…',
            onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
          );
          final yearDropdown = years.isEmpty
              ? null
              : AppFilterDropdown<String>(
                  label: 'Academic Year',
                  value: _yearId,
                  allLabel: 'All years',
                  items: [for (final y in years) (y.id, y.name)],
                  onChanged: (v) => setState(() => _yearId = v),
                );

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _summary(terms),
              const SizedBox(height: 24),
              AppDataTable<Term>(
                  rows: filtered,
                  rowsPerPage: 12,
                  initialSortColumn: 0,
                  emptyIcon: Icons.filter_alt_off_rounded,
                  emptyTitle: 'No matching terms',
                  emptyMessage:
                      'No term matches your search or filters. Try clearing '
                      'them to see everything.',
                  header: AppToolbar(
                    // Everything lives in the left-aligned `search` slot so the
                    // controls start from the left with no empty gap.
                    search: LayoutBuilder(
                      builder: (context, constraints) {
                        const gap = 12.0;
                        final isWide = constraints.maxWidth >= 640;

                        if (isWide) {
                          // Wide: search + year filter on one left-aligned line.
                          return Wrap(
                            spacing: gap,
                            runSpacing: gap,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              SizedBox(width: 320, child: searchField),
                              if (yearDropdown != null)
                                SizedBox(width: 200, child: yearDropdown),
                            ],
                          );
                        }

                        // Small: full-width search, filter full-width below.
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            searchField,
                            if (yearDropdown != null) ...[
                              const SizedBox(height: gap),
                              yearDropdown,
                            ],
                          ],
                        );
                      },
                    ),
                  ),
                  columns: [
                    AppColumn(
                      label: 'Term',
                      sortBy: (term) => term.name.toLowerCase(),
                      cell: (term) => NameCell(
                        term.name,
                        icon: Icons.date_range_rounded,
                      ),
                    ),
                    AppColumn(
                      label: 'Academic Year',
                      sortBy: yearName,
                      cell: (term) => ValueCell(yearName(term)),
                    ),
                    AppColumn(
                      label: 'Starts',
                      sortBy: (term) =>
                          term.startDate ??
                          DateTime.fromMillisecondsSinceEpoch(0),
                      cell: (term) => DateCell(term.startDate),
                    ),
                    AppColumn(
                      label: 'Ends',
                      sortBy: (term) =>
                          term.endDate ?? DateTime.fromMillisecondsSinceEpoch(0),
                      cell: (term) => DateCell(term.endDate),
                    ),
                    AppColumn(
                      label: 'Status',
                      cell: (term) => _termStatus(term),
                    ),
                    AppColumn(
                      label: 'Actions',
                      cell: (term) => RowActions([
                        RowAction(
                          icon: Icons.edit_outlined,
                          tooltip: 'Edit term',
                          onPressed: () => _openForm(existing: term),
                        ),
                        RowAction(
                          icon: Icons.delete_outline_rounded,
                          tooltip: 'Delete term',
                          danger: true,
                          onPressed: () => _confirmDelete(term),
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

  /// Derived from the term's own dates — no stored status field exists, and
  /// inventing one would drift from the repository.
  static Widget _termStatus(Term term) {
    final phase = _phaseOf(term);
    return switch (phase) {
      _Phase.running => const StatusBadge('Running', tone: BadgeTone.success),
      _Phase.upcoming => const StatusBadge('Upcoming', tone: BadgeTone.info),
      _Phase.completed => const StatusBadge(
        'Completed',
        tone: BadgeTone.neutral,
      ),
      _Phase.undated => const StatusBadge('No dates', tone: BadgeTone.warning),
    };
  }

  static _Phase _phaseOf(Term term) {
    final start = term.startDate;
    final end = term.endDate;
    if (start == null && end == null) return _Phase.undated;
    final now = DateTime.now();
    if (start != null && now.isBefore(start)) return _Phase.upcoming;
    if (end != null && now.isAfter(end)) return _Phase.completed;
    return _Phase.running;
  }

  Widget _summary(List<Term> terms) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final running = terms.where((x) => _phaseOf(x) == _Phase.running).length;
    final upcoming = terms.where((x) => _phaseOf(x) == _Phase.upcoming).length;
    final undated = terms.where((x) => _phaseOf(x) == _Phase.undated).length;

    final cards = <Widget>[
      StatCard(
        label: 'Total Terms',
        value: '${terms.length}',
        icon: Icons.date_range_rounded,
        caption: 'Across all academic years',
      ),
      StatCard(
        label: 'Running Now',
        value: '$running',
        icon: Icons.play_circle_outline_rounded,
        tint: t.green,
        caption: 'Currently in progress',
      ),
      StatCard(
        label: 'Upcoming',
        value: '$upcoming',
        icon: Icons.upcoming_outlined,
        tint: t.violet,
        caption: 'Scheduled to start',
      ),
      StatCard(
        label: 'Missing Dates',
        value: '$undated',
        icon: Icons.event_busy_outlined,
        tint: t.amber,
        caption: undated == 0 ? 'All terms dated' : 'Need start/end dates',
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

  Future<void> _openForm({Term? existing}) async {
    final editing = existing != null;
    final years = ref.read(academicYearsProvider).valueOrNull ?? const [];

    await AppFormPage.push(
      context,
      title: editing ? 'Edit Term' : 'Add Term',
      subtitle: editing
          ? 'Update ${existing.name} and the period it covers.'
          : 'Terms divide an academic year into reporting periods.',
      icon: Icons.date_range_rounded,
      submitLabel: editing ? 'Save Changes' : 'Create Term',
      successMessage: editing ? 'Term updated.' : 'Term added.',
      fields: [
        const SectionHeader(
          'Term details',
          subtitle: 'Name the term and choose the year it belongs to.',
        ),
        const TextSpec(
          'name',
          'Term Name',
          required: true,
          hintText: 'e.g. Term 1',
        ),
        DropdownSpec(
          'academicYearId',
          'Academic Year',
          required: true,
          items: [for (final y in years) (y.id, y.name)],
        ),
        const SectionHeader(
          'Period',
          subtitle: 'Used to mark the term as upcoming, running or completed.',
        ),
        const FieldRow([
          DateSpec('startDate', 'Start Date'),
          DateSpec('endDate', 'End Date'),
        ]),
      ],
      initialValues: {
        'name': existing?.name ?? '',
        'academicYearId': existing?.academicYearId,
        'startDate': existing?.startDate,
        'endDate': existing?.endDate,
      },
      onSubmit: (v) async {
        final repo = ref.read(termRepositoryProvider);
        final name = (v['name'] as String).trim();
        final academicYearId = v['academicYearId'] as String;
        final start = v['startDate'] as DateTime?;
        final end = v['endDate'] as DateTime?;
        if (start != null && end != null && end.isBefore(start)) {
          throw Exception('End date must be after the start date');
        }
        if (editing) {
          await repo.updateTerm(
            id: existing.id,
            name: name,
            academicYearId: academicYearId,
            startDate: start,
            endDate: end,
          );
        } else {
          await repo.addTerm(
            name: name,
            academicYearId: academicYearId,
            startDate: start,
            endDate: end,
          );
        }
        ref.invalidate(termsProvider);
      },
    );
  }

  Future<void> _confirmDelete(Term term) async {
    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Delete Term',
      message: 'Remove "${term.name}"? This cannot be undone.',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!confirmed) return;

    try {
      await ref.read(termRepositoryProvider).deleteTerm(term.id);
      ref.invalidate(termsProvider);
      if (mounted) AppSnackbar.success(context, 'Term deleted.');
    } catch (e) {
      if (mounted) AppSnackbar.error(context, 'Could not delete term: $e');
    }
  }
}

enum _Phase { upcoming, running, completed, undated }