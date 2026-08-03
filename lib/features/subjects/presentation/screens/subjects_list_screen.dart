import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../school_setup/presentation/controllers/school_counts_providers.dart';

import '../../data/subject_model.dart';
import '../../data/subjects_repository.dart';


/// Subjects — the catalogue of what is taught, per class. Search runs against
/// the loaded list rather than re-querying, so filtering is instant and the
/// table never flashes a spinner while you type.
class SubjectsListScreen extends ConsumerStatefulWidget {
  const SubjectsListScreen({super.key});

  @override
  ConsumerState<SubjectsListScreen> createState() =>
      _SubjectsListScreenState();
}

class _SubjectsListScreenState extends ConsumerState<SubjectsListScreen> {
  final SubjectsRepository _repo = SubjectsRepository();

  late Future<List<SubjectModel>> _future = _repo.fetchSubjects();
  String _query = '';
  String? _status;
  String? _className;

  void _reload() => setState(() => _future = _repo.fetchSubjects());

  @override
  Widget build(BuildContext context) {
    return PageScaffold(
      title: 'Subjects',
      subtitle: 'The catalogue of subjects taught in each class.',
      icon: Icons.menu_book_rounded,
      actions: [
        OutlinedButton.icon(
          onPressed: _reload,
          icon: const Icon(Icons.refresh_rounded, size: 18),
          label: const Text('Refresh'),
        ),
        FilledButton.icon(
          onPressed: () async {
            await context.push('/admin/subjects/add');
            if (mounted) _reload();
          },
          icon: const Icon(Icons.add_rounded, size: 18),
          label: const Text('Add Subject'),
        ),
      ],
      child: FutureBuilder<List<SubjectModel>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Padding(
              padding: EdgeInsets.only(top: 80),
              child: Center(child: CircularProgressIndicator()),
            );
          }
          if (snapshot.hasError) {
            return EmptyState(
              icon: Icons.error_outline_rounded,
              title: 'Could not load subjects',
              message: '${snapshot.error}',
              action: FilledButton.icon(
                onPressed: _reload,
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Retry'),
              ),
            );
          }

          final subjects = snapshot.data ?? const <SubjectModel>[];
          final classes = {for (final s in subjects) s.className}.toList()
            ..sort();

          final filtered = subjects.where((s) {
            final haystack =
                '${s.name} ${s.className} ${s.sectionName} ${s.teacherName ?? ''}'
                    .toLowerCase();
            if (!haystack.contains(_query)) return false;
            if (_status != null && s.status.toLowerCase() != _status) {
              return false;
            }
            if (_className != null && s.className != _className) return false;
            return true;
          }).toList();

          // Reusable controls so the toolbar can arrange them per screen size.
          final searchField = AppSearchField(
            hintText: 'Search subjects, classes, teachers…',
            onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
          );
          final classDropdown = classes.isEmpty
              ? null
              : AppFilterDropdown<String>(
                  label: 'Class',
                  value: _className,
                  allLabel: 'All classes',
                  items: [for (final c in classes) (c, c)],
                  onChanged: (v) => setState(() => _className = v),
                );
          final statusDropdown = AppFilterDropdown<String>(
            label: 'Status',
            value: _status,
            allLabel: 'All statuses',
            items: const [
              ('active', 'Active'),
              ('inactive', 'Inactive'),
            ],
            onChanged: (v) => setState(() => _status = v),
          );

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _summary(subjects, classes.length),
              const SizedBox(height: 24),
              AppDataTable<SubjectModel>(
                rows: filtered,
                rowsPerPage: 12,
                initialSortColumn: 0,
                emptyIcon: subjects.isEmpty
                    ? Icons.menu_book_outlined
                    : Icons.filter_alt_off_rounded,
                emptyTitle: subjects.isEmpty
                    ? 'No subjects yet'
                    : 'No matching subjects',
                emptyMessage: subjects.isEmpty
                    ? 'Add a subject to a class to start building the catalogue.'
                    : 'Nothing matches your search or filters.',
                emptyAction: subjects.isEmpty
                    ? FilledButton.icon(
                        onPressed: () async {
                          await context.push('/admin/subjects/add');
                          if (mounted) _reload();
                        },
                        icon: const Icon(Icons.add_rounded, size: 18),
                        label: const Text('Add Subject'),
                      )
                    : null,
                header: AppToolbar(
                  // Everything lives in the left-aligned `search` slot so the
                  // controls start from the left with no empty gap.
                  search: LayoutBuilder(
                    builder: (context, constraints) {
                      const gap = 12.0;
                      // Wide enough to fit search + both dropdowns on one line.
                      final isWide = constraints.maxWidth >= 640;

                      if (isWide) {
                        // Wide: single left-aligned row of fixed-width controls.
                        return Wrap(
                          spacing: gap,
                          runSpacing: gap,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            SizedBox(width: 320, child: searchField),
                            if (classDropdown != null)
                              SizedBox(width: 170, child: classDropdown),
                            SizedBox(width: 170, child: statusDropdown),
                          ],
                        );
                      }

                      // Small: full-width search, then the two dropdowns share
                      // a single line below via Expanded.
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          searchField,
                          const SizedBox(height: gap),
                          Row(
                            children: [
                              if (classDropdown != null) ...[
                                Expanded(child: classDropdown),
                                const SizedBox(width: gap),
                              ],
                              Expanded(child: statusDropdown),
                            ],
                          ),
                        ],
                      );
                    },
                  ),
                ),
                columns: [
                  AppColumn(
                    label: 'Subject',
                    sortBy: (s) => s.name.toLowerCase(),
                    cell: (s) =>
                        NameCell(s.name, icon: Icons.menu_book_rounded),
                  ),
                  AppColumn(
                    label: 'Class',
                    sortBy: (s) => s.className.toLowerCase(),
                    cell: (s) => ValueCell(s.className),
                  ),
                  AppColumn(
                    label: 'Section',
                    sortBy: (s) => s.sectionName.toLowerCase(),
                    cell: (s) => ValueCell(s.sectionName),
                  ),
                  AppColumn(
                    label: 'Teacher',
                    sortBy: (s) => s.teacherName ?? '',
                    cell: (s) => ValueCell(s.teacherName),
                  ),
                  AppColumn(
                    label: 'Added',
                    sortBy: (s) => s.createdAt,
                    cell: (s) => DateCell(s.createdAt),
                  ),
                  AppColumn(
                    label: 'Status',
                    sortBy: (s) => s.status,
                    cell: (s) => StatusBadge.forStatus(s.status),
                  ),
                  AppColumn(
                    label: 'Actions',
                    cell: (s) => RowActions([
                      RowAction(
                        icon: Icons.edit_outlined,
                        tooltip: 'Edit subject',
                        onPressed: () async {
                          await context.push(
                            '/admin/subjects/edit/${s.id}',
                            extra: s,
                          );
                          if (mounted) _reload();
                        },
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

  Widget _summary(List<SubjectModel> subjects, int classCount) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final active = subjects
        .where((s) => s.status.toLowerCase() == 'active')
        .length;
    final unassigned = subjects.where((s) => s.teacherId == null).length;
    // Real count when the school database is live; the catalogue otherwise.
    final subjectCount =
        ref.watch(schoolCountsProvider).valueOrNull?.subjects ??
        subjects.length;

    final cards = <Widget>[
      StatCard(
        label: 'Total Subjects',
        value: '$subjectCount',
        icon: Icons.menu_book_rounded,
        caption: 'In the catalogue',
      ),
      StatCard(
        label: 'Active',
        value: '$active',
        icon: Icons.check_circle_outline_rounded,
        tint: t.green,
        caption: '${subjects.length - active} inactive',
      ),
      StatCard(
        label: 'Classes Covered',
        value: '$classCount',
        icon: Icons.class_rounded,
        tint: t.violet,
        caption: 'With at least one subject',
      ),
      StatCard(
        label: 'Unassigned',
        value: '$unassigned',
        icon: Icons.person_off_outlined,
        tint: t.amber,
        caption: unassigned == 0
            ? 'Every subject has a teacher'
            : 'Awaiting a teacher',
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
}