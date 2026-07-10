import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_tokens.dart'; // apna sahi path check kar lein
import '../controllers/class_providers.dart';
import '../controllers/section_providers.dart';
import '../../domain/entities/school_class.dart';
import '../widgets/pretty_card.dart';

class ClassesPage extends ConsumerStatefulWidget {
  const ClassesPage({super.key});

  @override
  ConsumerState<ClassesPage> createState() => _ClassesPageState();
}

class _ClassesPageState extends ConsumerState<ClassesPage> {
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final classesAsync = ref.watch(classesProvider);

    return Scaffold(
      backgroundColor: t.bg,
      appBar: AppBar(title: const Text('Classes')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: PrettyCard(
          title: 'Classes',
          subtitle: 'All classes organized under their sections',
          action: FilledButton.icon(
            onPressed: () => _showClassDialog(context),
            icon: const Icon(Icons.add, size: 18),
            label: const Text('Add Class'),
            style: FilledButton.styleFrom(backgroundColor: t.royal),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: 'Search classes...',
                  prefixIcon: const Icon(Icons.search, size: 20),
                  isDense: true,
                ),
                onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
              ),
              const SizedBox(height: 18),
              classesAsync.when(
                loading: () => const Padding(
                  padding: EdgeInsets.symmetric(vertical: 40),
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (e, _) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: Text('Error: $e', style: TextStyle(color: t.red)),
                ),
                data: (rows) {
                  final filtered = rows.where((c) {
                    final haystack = '${c.name} ${c.sectionName ?? ''}'.toLowerCase();
                    return haystack.contains(_query);
                  }).toList();

                  if (filtered.isEmpty) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 40),
                      child: Center(
                        child: Text('No classes found.', style: TextStyle(color: t.gray)),
                      ),
                    );
                  }

                  return SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: DataTable(
                      headingRowColor: WidgetStatePropertyAll(t.bg2),
                      columns: const [
                        DataColumn(label: Text('Class Name')),
                        DataColumn(label: Text('Section')),
                        DataColumn(label: Text('Students')),
                        DataColumn(label: Text('Actions')),
                      ],
                      rows: filtered.map((c) {
                        return DataRow(cells: [
                          DataCell(Text(c.name,
                              style: const TextStyle(fontWeight: FontWeight.w700))),
                          DataCell(Text(c.sectionName ?? '-')),
                          DataCell(Text('${c.studentCount}')),
                          DataCell(Row(
                            children: [
                              IconButton(
                                icon: const Icon(Icons.edit, size: 18),
                                tooltip: 'Edit',
                                onPressed: () => _showClassDialog(context, existing: c),
                              ),
                              IconButton(
                                icon: Icon(Icons.delete, size: 18, color: t.red),
                                tooltip: 'Delete',
                                onPressed: () => _confirmDelete(context, c),
                              ),
                            ],
                          )),
                        ]);
                      }).toList(),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showClassDialog(BuildContext context, {SchoolClass? existing}) {
    showDialog(
      context: context,
      builder: (_) => _ClassFormDialog(existing: existing),
    ).then((_) => ref.invalidate(classesProvider));
  }

  Future<void> _confirmDelete(BuildContext context, SchoolClass c) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Class'),
        content: Text('Remove "${c.name}"? This cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await ref.read(classRepositoryProvider).deleteClass(c.id);
      ref.invalidate(classesProvider);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Failed: $e')));
      }
    }
  }
}

class _ClassFormDialog extends ConsumerStatefulWidget {
  const _ClassFormDialog({this.existing});
  final SchoolClass? existing;

  @override
  ConsumerState<_ClassFormDialog> createState() => _ClassFormDialogState();
}

class _ClassFormDialogState extends ConsumerState<_ClassFormDialog> {
  late final _nameController = TextEditingController(text: widget.existing?.name ?? '');
  String? _selectedSectionId;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _selectedSectionId = widget.existing?.sectionId;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final sectionsAsync = ref.watch(sectionsProvider);
    final isEditing = widget.existing != null;

    return AlertDialog(
      title: Text(isEditing ? 'Edit Class' : 'Add Class'),
      content: SizedBox(
        width: 400,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(labelText: 'Class Name'),
            ),
            const SizedBox(height: 12),
            sectionsAsync.when(
              loading: () => const LinearProgressIndicator(),
              error: (_, _) => const Text('Could not load sections'),
              data: (rows) => DropdownButtonFormField<String>(
                initialValue: _selectedSectionId,
                decoration: const InputDecoration(labelText: 'Section'),
                items: rows
                    .map((r) => DropdownMenuItem(value: r.id, child: Text(r.name)))
                    .toList(),
                onChanged: (v) => setState(() => _selectedSectionId = v),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: Text(isEditing ? 'Update' : 'Add'),
        ),
      ],
    );
  }

  Future<void> _save() async {
    final name = _nameController.text.trim();
    if (name.isEmpty || _selectedSectionId == null) return;

    setState(() => _saving = true);
    final repo = ref.read(classRepositoryProvider);
    try {
      if (widget.existing != null) {
        await repo.updateClass(
          id: widget.existing!.id,
          name: name,
          sectionId: _selectedSectionId!,
        );
      } else {
        await repo.addClass(name: name, sectionId: _selectedSectionId!);
      }
      if (mounted) Navigator.pop(context);
    } catch (e) {
      setState(() => _saving = false);
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Failed: $e')));
      }
    }
  }
}