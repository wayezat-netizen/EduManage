import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/widgets.dart';


/// Local management surface for organisation data until these records are
/// backed by the School Setup API. Changes remain available for this session.
final organisationDirectoryProvider =
    StateNotifierProvider<_OrganisationDirectory, List<OrganisationItem>>(
      (ref) => _OrganisationDirectory(),
    );

class OrganisationItem {
  const OrganisationItem({
    required this.id,
    required this.name,
    required this.description,
    required this.addedAt,
    this.department,
  });

  final String id;
  final String name;
  final String description;
  final DateTime addedAt;

  /// Non-null marks this record as a *post* (a job title) owned by the named
  /// department; null marks it as a department itself.
  final String? department;

  OrganisationItem copyWith({
    String? name,
    String? description,
    String? department,
  }) => OrganisationItem(
    id: id,
    name: name ?? this.name,
    description: description ?? this.description,
    department: department ?? this.department,
    addedAt: addedAt,
  );
}

class _OrganisationDirectory extends StateNotifier<List<OrganisationItem>> {
  _OrganisationDirectory()
    : super([
        OrganisationItem(
          id: 'department-senior',
          name: 'Senior Section',
          description: 'Grades 9 to 12',
          addedAt: DateTime(2026, 1, 4),
        ),
        OrganisationItem(
          id: 'department-middle',
          name: 'Middle Section',
          description: 'Grades 6 to 8',
          addedAt: DateTime(2026, 1, 4),
        ),
        OrganisationItem(
          id: 'department-junior',
          name: 'Junior Section',
          description: 'Pre-primary to Grade 5',
          addedAt: DateTime(2026, 1, 4),
        ),
        OrganisationItem(
          id: 'department-cambridge',
          name: 'Cambridge',
          description: 'Cambridge programme',
          addedAt: DateTime(2026, 1, 4),
        ),
        OrganisationItem(
          id: 'post-teacher',
          name: 'Teacher',
          department: 'Senior Section',
          description: 'Teaching and learning',
          addedAt: DateTime(2026, 1, 5),
        ),
        OrganisationItem(
          id: 'post-vp',
          name: 'Vice Principal',
          department: 'Senior Section',
          description: 'Academic leadership',
          addedAt: DateTime(2026, 1, 5),
        ),
        OrganisationItem(
          id: 'post-lab',
          name: 'Computer Lab Assistant',
          department: 'Middle Section',
          description: 'Computer laboratory support',
          addedAt: DateTime(2026, 1, 5),
        ),
      ]);

  void update(OrganisationItem item) => state = [
    for (final current in state)
      if (current.id == item.id) item else current,
  ];

  void add(OrganisationItem item) => state = [...state, item];

  void remove(String id) => state = [
    for (final current in state)
      if (current.id != id) current,
  ];
}

/// Departments and Posts are the same record shape viewed two ways — a post is
/// a department-owned job title — so one screen serves both routes, keyed by
/// [posts]. Splitting them would duplicate the whole CRUD surface.
class OrganisationDirectoryPage extends ConsumerStatefulWidget {
  const OrganisationDirectoryPage({super.key, required this.posts});

  final bool posts;

  @override
  ConsumerState<OrganisationDirectoryPage> createState() =>
      _OrganisationDirectoryPageState();
}

class _OrganisationDirectoryPageState
    extends ConsumerState<OrganisationDirectoryPage> {
  String _query = '';
  String? _department;

  bool get _posts => widget.posts;

  @override
  void didUpdateWidget(covariant OrganisationDirectoryPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    // The same State survives when the router swaps Departments ↔ Posts, so a
    // filter left behind on one view must not silently apply to the other.
    if (oldWidget.posts != widget.posts) {
      _query = '';
      _department = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final all = ref.watch(organisationDirectoryProvider);
    final departments = all.where((e) => e.department == null).toList();
    final entries = all
        .where((e) => _posts ? e.department != null : e.department == null)
        .toList();

    final filtered = entries.where((e) {
      final haystack = '${e.name} ${e.description} ${e.department ?? ''}'
          .toLowerCase();
      if (!haystack.contains(_query)) return false;
      if (_department != null && e.department != _department) return false;
      return true;
    }).toList();

    return PageScaffold(
      title: _posts ? 'Posts' : 'Section Levels',
      subtitle: _posts
          ? 'Define the job posts staff can be appointed to and their section level.'
          : 'Organize the school into levels such as Senior, Middle and Cambridge.',
      breadcrumbs: ['School Setup', _posts ? 'Posts' : 'Section Levels'],
      icon: _posts ? Icons.work_outline_rounded : Icons.account_tree_rounded,
      action: FilledButton.icon(
        onPressed: () => _openForm(departments),
        icon: const Icon(Icons.add_rounded, size: 18),
        label: Text(_posts ? 'Add Post' : 'Add Level'),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _summary(all, departments, entries),
          const SizedBox(height: 24),
          PageSection(
            title: _posts ? 'All posts' : 'All section levels',
            subtitle: _posts
                ? 'Every post, grouped by its section level.'
                : 'Every section level defined for the school.',
            child: AppDataTable<OrganisationItem>(
              rows: filtered,
              rowsPerPage: 12,
              initialSortColumn: 0,
              emptyIcon: _posts
                  ? Icons.work_outline_rounded
                  : Icons.account_tree_outlined,
              emptyTitle: entries.isEmpty
                  ? (_posts ? 'No posts yet' : 'No section levels yet')
                  : 'No matching records',
              emptyMessage: entries.isEmpty
                  ? (_posts
                        ? 'Create a post so staff can be appointed to a defined role.'
                        : 'Create a section level to group classes and staff.')
                  : 'Nothing matches your search or filters.',
              emptyAction: entries.isEmpty
                  ? FilledButton.icon(
                      onPressed: () => _openForm(departments),
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: Text(_posts ? 'Add Post' : 'Add Level'),
                    )
                  : null,
              header: AppToolbar(
                search: AppSearchField(
                  hintText: _posts
                      ? 'Search posts…'
                      : 'Search departments…',
                  onChanged: (v) =>
                      setState(() => _query = v.trim().toLowerCase()),
                ),
                filters: [
                  if (_posts && departments.isNotEmpty)
                    AppFilterDropdown<String>(
                      label: 'Section Level',
                      value: _department,
                      allLabel: 'All section levels',
                      items: [for (final d in departments) (d.name, d.name)],
                      onChanged: (v) => setState(() => _department = v),
                    ),
                ],
                trailing: [
                  AppResultCount(
                    shown: filtered.length,
                    total: entries.length,
                    noun: _posts ? 'post' : 'section level',
                  ),
                ],
              ),
              columns: [
                AppColumn(
                  label: _posts ? 'Post' : 'Section Level',
                  sortBy: (e) => e.name.toLowerCase(),
                  cell: (e) => NameCell(
                    e.name,
                    icon: _posts
                        ? Icons.work_outline_rounded
                        : Icons.account_tree_rounded,
                  ),
                ),
                if (_posts)
                  AppColumn(
                    label: 'Section Level',
                    sortBy: (e) => e.department ?? '',
                    cell: (e) => ValueCell(e.department),
                  ),
                AppColumn(
                  label: 'Description',
                  sortBy: (e) => e.description.toLowerCase(),
                  cell: (e) => ValueCell(e.description, maxWidth: 320),
                ),
                if (!_posts)
                  AppColumn(
                    label: 'Posts',
                    numeric: true,
                    sortBy: (e) => _postsIn(all, e.name),
                    cell: (e) => CountCell(_postsIn(all, e.name)),
                  ),
                AppColumn(
                  label: 'Added',
                  sortBy: (e) => e.addedAt,
                  cell: (e) => DateCell(e.addedAt),
                ),
                AppColumn(
                  label: 'Actions',
                  cell: (e) => RowActions([
                    RowAction(
                      icon: Icons.edit_outlined,
                      tooltip: _posts ? 'Edit post' : 'Edit section level',
                      onPressed: () => _openForm(departments, existing: e),
                    ),
                    RowAction(
                      icon: Icons.delete_outline_rounded,
                      tooltip: _posts ? 'Delete post' : 'Delete section level',
                      danger: true,
                      onPressed: () => _confirmDelete(all, e),
                    ),
                  ]),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static int _postsIn(List<OrganisationItem> all, String department) =>
      all.where((e) => e.department == department).length;

  Widget _summary(
    List<OrganisationItem> all,
    List<OrganisationItem> departments,
    List<OrganisationItem> entries,
  ) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final posts = all.where((e) => e.department != null).toList();
    final documented = entries.where((e) => e.description.isNotEmpty).length;
    final empty = departments
        .where((d) => _postsIn(all, d.name) == 0)
        .length;

    return StatCardGrid(
      children: [
        StatCard(
          label: _posts ? 'Total Posts' : 'Total Section Levels',
          value: '${entries.length}',
          icon: _posts
              ? Icons.work_outline_rounded
              : Icons.account_tree_rounded,
          caption: _posts ? 'Appointable roles' : 'School divisions',
        ),
        StatCard(
          label: _posts ? 'Section Levels' : 'Posts Defined',
          value: '${_posts ? departments.length : posts.length}',
          icon: _posts
              ? Icons.account_tree_rounded
              : Icons.work_outline_rounded,
          tint: t.violet,
          caption: _posts ? 'Owning these posts' : 'Across all levels',
        ),
        StatCard(
          label: 'Documented',
          value: '$documented',
          icon: Icons.notes_rounded,
          tint: t.green,
          caption: documented == entries.length
              ? 'All have a description'
              : '${entries.length - documented} missing a description',
        ),
        StatCard(
          label: _posts ? 'Unassigned' : 'Empty Section Levels',
          value: _posts
              ? '${posts.where((p) => !departments.any((d) => d.name == p.department)).length}'
              : '$empty',
          icon: Icons.help_outline_rounded,
          tint: t.amber,
          caption: _posts
              ? 'Posts with no known section level'
              : 'Section levels with no posts',
        ),
      ],
    );
  }

  /// Full-page create/edit, replacing the hand-built `AlertDialog`s these two
  /// views used to carry — same schema-driven form as every other setup screen.
  Future<void> _openForm(
    List<OrganisationItem> departments, {
    OrganisationItem? existing,
  }) async {
    final editing = existing != null;
    final noun = _posts ? 'Post' : 'Section Level';
    final options = [for (final d in departments) (d.name, d.name)];

    await AppFormPage.push(
      context,
      title: '${editing ? 'Edit' : 'Add'} $noun',
      subtitle: _posts
          ? 'Posts are the job titles staff can be appointed to.'
          : 'Section levels group the classes, posts and staff beneath them.',
      icon: _posts ? Icons.work_outline_rounded : Icons.account_tree_rounded,
      breadcrumbs: ['School Setup', _posts ? 'Posts' : 'Section Levels'],
      submitLabel: editing ? 'Save Changes' : 'Create $noun',
      successMessage: editing ? '$noun updated.' : '$noun added.',
      fields: [
        SectionHeader(
          '$noun details',
          subtitle: _posts
              ? 'Name the post and choose the section level that owns it.'
              : 'Name the section level and describe what it covers.',
        ),
        TextSpec(
          'name',
          '$noun Name',
          required: true,
          hintText: _posts ? 'e.g. Science Teacher' : 'e.g. Junior Section',
        ),
        if (_posts && options.isNotEmpty)
          DropdownSpec(
            'department',
            'Section Level',
            required: true,
            items: options,
          ),
        TextSpec(
          'description',
          'Description',
          maxLines: 3,
          hintText: _posts
              ? 'Brief responsibilities for this post.'
              : 'What this section level covers.',
        ),
      ],
      initialValues: {
        'name': existing?.name ?? '',
        'department':
            existing?.department ??
            (_posts && options.isNotEmpty ? options.first.$1 : null),
        'description': existing?.description ?? '',
      },
      onSubmit: (v) async {
        final name = (v['name'] as String).trim();
        final description = (v['description'] as String? ?? '').trim();
        final department = _posts ? v['department'] as String? : null;
        final notifier = ref.read(organisationDirectoryProvider.notifier);

        if (editing) {
          notifier.update(
            OrganisationItem(
              id: existing.id,
              name: name,
              description: description,
              department: department,
              addedAt: existing.addedAt,
            ),
          );
        } else {
          notifier.add(
            OrganisationItem(
              id: '${_posts ? 'post' : 'department'}-'
                  '${DateTime.now().microsecondsSinceEpoch}',
              name: name,
              description: description,
              department: department,
              addedAt: DateTime.now(),
            ),
          );
        }
      },
    );
  }

  Future<void> _confirmDelete(
    List<OrganisationItem> all,
    OrganisationItem entry,
  ) async {
    // Removing a department would orphan every post pointing at it, so that
    // case is refused rather than silently breaking those records.
    if (!_posts) {
      final dependents = _postsIn(all, entry.name);
      if (dependents > 0) {
        AppSnackbar.error(
          context,
          '${entry.name} still has $dependents '
          '${dependents == 1 ? 'post' : 'posts'}. Move or delete them first.',
        );
        return;
      }
    }

final noun = _posts ? 'Post' : 'Section Level';    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Delete $noun',
      message: 'Remove "${entry.name}"? This cannot be undone.',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!confirmed) return;

    ref.read(organisationDirectoryProvider.notifier).remove(entry.id);
    if (mounted) AppSnackbar.success(context, '$noun deleted.');
  }
}
