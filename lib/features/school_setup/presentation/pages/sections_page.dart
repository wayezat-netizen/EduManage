import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/widgets.dart';
import '../../domain/entities/section.dart';
import '../controllers/class_providers.dart';
import '../controllers/section_providers.dart';


/// Sections — the top level of the school's academic structure. Classes hang
/// off a section, so this page leads with the counts an administrator checks
/// first (how many sections, how many are open, how much of the school they
/// cover) before the table itself.
class SectionsPage extends ConsumerStatefulWidget {
  const SectionsPage({super.key});

  @override
  ConsumerState<SectionsPage> createState() => _SectionsPageState();
}

class _SectionsPageState extends ConsumerState<SectionsPage> {
  String _query = '';
  String? _status;
  String? _group;

  @override
  Widget build(BuildContext context) {
    final sectionsAsync = ref.watch(sectionsProvider);
    final classes = ref.watch(classesProvider).valueOrNull ?? const [];

    return PageScaffold(
      title: 'Sections',
      subtitle: 'Group classes under a section and assign its vice principal.',
      breadcrumbs: const ['School Setup', 'Sections'],
      icon: Icons.category_rounded,
      action: FilledButton.icon(
        onPressed: () => context.push('/admin/sections/add'),
        icon: const Icon(Icons.add_rounded, size: 18),
        label: const Text('Add Section'),
      ),
      child: AsyncView<List<Section>>(
        value: sectionsAsync,
        refresh: sectionsProvider,
        emptyIcon: Icons.category_outlined,
        emptyTitle: 'No sections yet',
        emptyMessage:
            'Sections are the top level of your school structure. Create one to '
            'start adding classes.',
        builder: (sections) {
          int classesIn(Section s) =>
              classes.where((c) => c.sectionId == s.id).length;

          final groups = {
            for (final s in sections)
              if (s.groupType case final g? when g.isNotEmpty) g,
          }.toList()..sort();

          final filtered = sections.where((s) {
            final haystack = [
              s.name,
              s.description ?? '',
              s.vicePrincipalName ?? '',
              s.groupType ?? '',
            ].join(' ').toLowerCase();
            if (!haystack.contains(_query)) return false;
            if (_status != null && s.status != _status) return false;
            if (_group != null && s.groupType != _group) return false;
            return true;
          }).toList();

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _summary(sections, classes.length),
              const SizedBox(height: 24),
              PageSection(
                title: 'All sections',
                subtitle: 'Search, filter and manage every section.',
                child: AppDataTable<Section>(
                  rows: filtered,
                  rowsPerPage: 12,
                  initialSortColumn: 0,
                  emptyIcon: Icons.filter_alt_off_rounded,
                  emptyTitle: 'No matching sections',
                  emptyMessage:
                      'No section matches your search or filters. Try clearing '
                      'them to see everything.',
                  header: AppToolbar(
                    search: AppSearchField(
                      hintText: 'Search sections, vice principals…',
                      onChanged: (v) =>
                          setState(() => _query = v.trim().toLowerCase()),
                    ),
                    filters: [
                      AppFilterDropdown<String>(
                        label: 'Status',
                        value: _status,
                        allLabel: 'All statuses',
                        items: const [('active', 'Active'), ('locked', 'Locked')],
                        onChanged: (v) => setState(() => _status = v),
                      ),
                      if (groups.isNotEmpty)
                        AppFilterDropdown<String>(
                          label: 'Group',
                          value: _group,
                          allLabel: 'All groups',
                          items: [for (final g in groups) (g, g)],
                          onChanged: (v) => setState(() => _group = v),
                        ),
                    ],
                    trailing: [
                      AppResultCount(
                        shown: filtered.length,
                        total: sections.length,
                        noun: 'section',
                      ),
                    ],
                  ),
                  columns: [
                    AppColumn(
                      label: 'Section',
                      sortBy: (s) => s.name.toLowerCase(),
                      cell: (s) => NameCell(
                        s.name,
                        subtitle: s.description,
                        icon: Icons.category_rounded,
                      ),
                    ),
                    AppColumn(
                      label: 'Group',
                      sortBy: (s) => s.groupType ?? '',
                      cell: (s) => ValueCell(s.groupType),
                    ),
                    AppColumn(
                      label: 'Vice Principal',
                      sortBy: (s) => s.vicePrincipalName ?? '',
                      cell: (s) => ValueCell(s.vicePrincipalName),
                    ),
                    AppColumn(
                      label: 'Classes',
                      numeric: true,
                      sortBy: classesIn,
                      cell: (s) => CountCell(classesIn(s)),
                    ),
                    AppColumn(
                      label: 'Students',
                      numeric: true,
                      sortBy: (s) => s.students,
                      cell: (s) => CountCell(s.students),
                    ),
                    AppColumn(
                      label: 'Created',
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
                          tooltip: 'Edit section',
                          onPressed: () => context.push(
                            '/admin/sections/edit/${s.id}',
                            extra: s,
                          ),
                        ),
                        RowAction(
                          icon: s.isLocked
                              ? Icons.lock_open_rounded
                              : Icons.lock_outline_rounded,
                          tooltip: s.isLocked
                              ? 'Unlock section'
                              : 'Lock section',
                          onPressed: () => _toggleLock(s),
                        ),
                      ]),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _summary(List<Section> sections, int totalClasses) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final active = sections.where((s) => !s.isLocked).length;
    final locked = sections.length - active;
    final students = sections.fold<int>(0, (sum, s) => sum + s.students);

    return StatCardGrid(
      children: [
        StatCard(
          label: 'Total Sections',
          value: '${sections.length}',
          icon: Icons.category_rounded,
          caption: 'Across the school',
        ),
        StatCard(
          label: 'Active',
          value: '$active',
          icon: Icons.check_circle_outline_rounded,
          tint: t.green,
          caption: locked == 0 ? 'All sections open' : '$locked locked',
        ),
        StatCard(
          label: 'Classes',
          value: '$totalClasses',
          icon: Icons.class_rounded,
          tint: t.violet,
          caption: 'Assigned to sections',
        ),
        StatCard(
          label: 'Students',
          value: '$students',
          icon: Icons.people_alt_rounded,
          tint: t.amber,
          caption: 'Enrolled across sections',
        ),
      ],
    );
  }

  Future<void> _toggleLock(Section s) async {
    try {
      await ref
          .read(sectionRepositoryProvider)
          .updateSection(
            id: s.id,
            name: s.name,
            description: s.description ?? '',
            status: s.isLocked ? 'active' : 'locked',
            vicePrincipalId: s.vicePrincipalId,
            vicePrincipalName: s.vicePrincipalName,
            groupType: s.groupType,
            createdAt: s.createdAt,
          );
      ref.invalidate(sectionsProvider);
      if (mounted) {
        AppSnackbar.success(
          context,
          s.isLocked ? '${s.name} unlocked.' : '${s.name} locked.',
        );
      }
    } catch (e) {
      if (mounted) AppSnackbar.error(context, 'Could not update section: $e');
    }
  }
}
