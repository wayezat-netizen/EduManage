import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/widgets.dart';

/// Local management surface for organisation data until these records are
/// backed by the School Setup API. Changes remain available for this session.
final organisationDirectoryProvider =
    StateNotifierProvider<_OrganisationDirectory, List<_OrganisationItem>>(
      (ref) => _OrganisationDirectory(),
    );

class _OrganisationItem {
  const _OrganisationItem({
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
  final String? department;

  _OrganisationItem copyWith({
    String? name,
    String? description,
    String? department,
  }) => _OrganisationItem(
    id: id,
    name: name ?? this.name,
    description: description ?? this.description,
    department: department ?? this.department,
    addedAt: addedAt,
  );
}

class _OrganisationDirectory extends StateNotifier<List<_OrganisationItem>> {
  _OrganisationDirectory()
    : super([
        _OrganisationItem(
          id: 'department-senior',
          name: 'Senior Section',
          description: 'Grades 9 to 12',
          addedAt: DateTime(2026, 1, 4),
        ),
        _OrganisationItem(
          id: 'department-middle',
          name: 'Middle Section',
          description: 'Grades 6 to 8',
          addedAt: DateTime(2026, 1, 4),
        ),
        _OrganisationItem(
          id: 'department-junior',
          name: 'Junior Section',
          description: 'Pre-primary to Grade 5',
          addedAt: DateTime(2026, 1, 4),
        ),
        _OrganisationItem(
          id: 'department-cambridge',
          name: 'Cambridge',
          description: 'Cambridge programme',
          addedAt: DateTime(2026, 1, 4),
        ),
        _OrganisationItem(
          id: 'post-teacher',
          name: 'Teacher',
          department: 'Senior Section',
          description: 'Teaching and learning',
          addedAt: DateTime(2026, 1, 5),
        ),
        _OrganisationItem(
          id: 'post-vp',
          name: 'Vice Principal',
          department: 'Senior Section',
          description: 'Academic leadership',
          addedAt: DateTime(2026, 1, 5),
        ),
        _OrganisationItem(
          id: 'post-lab',
          name: 'Computer Lab Assistant',
          department: 'Middle Section',
          description: 'Computer laboratory support',
          addedAt: DateTime(2026, 1, 5),
        ),
      ]);

  void update(_OrganisationItem item) => state = [
    for (final current in state)
      if (current.id == item.id) item else current,
  ];

  void add(_OrganisationItem item) => state = [...state, item];
}

class OrganisationDirectoryPage extends ConsumerWidget {
  const OrganisationDirectoryPage({super.key, required this.posts});
  final bool posts;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entries = ref
        .watch(organisationDirectoryProvider)
        .where(
          (entry) =>
              posts ? entry.department != null : entry.department == null,
        )
        .toList();
    final title = posts ? 'Posts' : 'Departments';
    return PageScaffold(
      title: title,
      subtitle: posts
          ? 'Define job posts and their owning departments.'
          : 'Manage school divisions such as Senior, Middle, Junior, and Cambridge.',
      action: FilledButton.icon(
        onPressed: () => posts ? _addPost(context, ref) : _addDepartment(context, ref),
        icon: const Icon(Icons.add_rounded),
        label: Text(posts ? 'Add New Post' : 'Add Department'),
      ),
      child: AppDataTable<_OrganisationItem>(
        rows: entries,
        columns: [
          AppColumn(
            label: posts ? 'Post Name' : 'Department Name',
            cell: (e) => Text(e.name),
            sortBy: (e) => e.name,
          ),
          if (posts)
            AppColumn(
              label: 'Department',
              cell: (e) => Text(e.department ?? '—'),
            ),
          AppColumn(label: 'Description', cell: (e) => Text(e.description)),
          AppColumn(label: 'Added Date', cell: (e) => Text(_date(e.addedAt))),
          AppColumn(
            label: 'Actions',
            cell: (e) => TextButton.icon(
              onPressed: () => _edit(context, ref, e, posts),
              icon: const Icon(Icons.edit_outlined, size: 16),
              label: const Text('Edit'),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _addPost(BuildContext context, WidgetRef ref) async {
    final name = TextEditingController();
    final description = TextEditingController();
    var department = 'Senior Section';
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Add New Post'),
          content: SizedBox(
            width: 420,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextField(
                controller: name,
                autofocus: true,
                decoration: const InputDecoration(
                  labelText: 'Post Name',
                  hintText: 'e.g. Science Teacher',
                ),
              ),
              DropdownButtonFormField<String>(
                initialValue: department,
                decoration: const InputDecoration(labelText: 'Department'),
                items: const [
                  'Senior Section',
                  'Middle Section',
                  'Junior Section',
                  'Cambridge',
                ].map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
                onChanged: (v) => setState(() => department = v ?? department),
              ),
              TextField(
                controller: description,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Description',
                  hintText: 'Brief responsibilities for this post',
                ),
              ),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
            FilledButton(
              onPressed: () {
                if (name.text.trim().isNotEmpty) {
                  Navigator.pop(context, true);
                }
              },
              child: const Text('Add Post'),
            ),
          ],
        ),
      ),
    );
    if (saved == true) {
      ref.read(organisationDirectoryProvider.notifier).add(_OrganisationItem(
        id: 'post-${DateTime.now().microsecondsSinceEpoch}',
        name: name.text.trim(),
        department: department,
        description: description.text.trim(),
        addedAt: DateTime.now(),
      ));
    }
    name.dispose();
    description.dispose();
  }

  Future<void> _addDepartment(BuildContext context, WidgetRef ref) async {
    final name = TextEditingController();
    final description = TextEditingController();
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add Department'),
        content: SizedBox(width: 420, child: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: name, autofocus: true, decoration: const InputDecoration(labelText: 'Department Name', hintText: 'e.g. Junior')),
          TextField(controller: description, maxLines: 3, decoration: const InputDecoration(labelText: 'Description')),
        ])),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, name.text.trim().isNotEmpty), child: const Text('Add Department')),
        ],
      ),
    );
    if (saved == true) ref.read(organisationDirectoryProvider.notifier).add(_OrganisationItem(
      id: 'department-${DateTime.now().microsecondsSinceEpoch}', name: name.text.trim(),
      description: description.text.trim(), addedAt: DateTime.now(),
    ));
    name.dispose();
    description.dispose();
  }

  Future<void> _edit(
    BuildContext context,
    WidgetRef ref,
    _OrganisationItem entry,
    bool isPost,
  ) async {
    final name = TextEditingController(text: entry.name);
    final description = TextEditingController(text: entry.description);
    String department = entry.department ?? 'Senior Section';
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text('Edit ${isPost ? 'Post' : 'Department'}'),
          content: SizedBox(
            width: 420,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: name,
                  decoration: InputDecoration(
                    labelText: isPost ? 'Post Name' : 'Department Name',
                  ),
                ),
                if (isPost)
                  DropdownButtonFormField<String>(
                    initialValue: department,
                    decoration: const InputDecoration(labelText: 'Department'),
                    items:
                        const [
                              'Senior Section',
                              'Middle Section',
                              'Junior Section',
                              'Cambridge',
                            ]
                            .map(
                              (v) => DropdownMenuItem(value: v, child: Text(v)),
                            )
                            .toList(),
                    onChanged: (v) =>
                        setState(() => department = v ?? department),
                  ),
                TextField(
                  controller: description,
                  decoration: const InputDecoration(labelText: 'Description'),
                  maxLines: 3,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Update'),
            ),
          ],
        ),
      ),
    );
    if (saved == true) {
      ref
          .read(organisationDirectoryProvider.notifier)
          .update(
            entry.copyWith(
              name: name.text.trim(),
              description: description.text.trim(),
              department: isPost ? department : null,
            ),
          );
    }
  }
}

String _date(DateTime date) =>
    '${date.day.toString().padLeft(2, '0')} ${_month(date.month)} ${date.year}';
String _month(int month) => const [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
][month - 1];
