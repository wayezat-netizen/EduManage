import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_tokens.dart'; // adjust path if different
import '../controllers/section_providers.dart';
import '../../domain/entities/section.dart';
import '../widgets/pretty_card.dart';
import '../widgets/status_pill.dart';

class SectionsPage extends ConsumerStatefulWidget {
  const SectionsPage({super.key});

  @override
  ConsumerState<SectionsPage> createState() => _SectionsPageState();
}

class _SectionsPageState extends ConsumerState<SectionsPage> {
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
    final sectionsAsync = ref.watch(sectionsProvider);

    return Scaffold(
      backgroundColor: t.bg,
      appBar: AppBar(title: const Text('Sections')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: PrettyCard(
          title: 'Sections',
          subtitle: 'Group your classes under sections like Middle, SSC, A Level',
          action: FilledButton.icon(
            onPressed: () => _showSectionDialog(context),
            icon: const Icon(Icons.add, size: 18),
            label: const Text('Add Section'),
            style: FilledButton.styleFrom(backgroundColor: t.royal),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: 'Search sections...',
                  prefixIcon: const Icon(Icons.search, size: 20),
                  isDense: true,
                ),
                onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
              ),
              const SizedBox(height: 18),
              sectionsAsync.when(
                loading: () => const Padding(
                  padding: EdgeInsets.symmetric(vertical: 40),
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (e, _) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: Text('Error: $e', style: TextStyle(color: t.red)),
                ),
                data: (rows) {
                  final filtered = rows
                      .where((r) => r.name.toLowerCase().contains(_query))
                      .toList();

                  if (filtered.isEmpty) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 40),
                      child: Center(
                        child: Text('No sections found.',
                            style: TextStyle(color: t.gray)),
                      ),
                    );
                  }

                  return SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: DataTable(
                      headingRowColor: WidgetStatePropertyAll(t.bg2),
                      columns: const [
                        DataColumn(label: Text('Section')),
                        DataColumn(label: Text('Description')),
                        DataColumn(label: Text('Students')),
                        DataColumn(label: Text('Classes')),
                        DataColumn(label: Text('Status')),
                        DataColumn(label: Text('Actions')),
                      ],
                      rows: filtered.map((s) {
                        return DataRow(cells: [
                          DataCell(Text(s.name,
                              style: const TextStyle(fontWeight: FontWeight.w700))),
                          DataCell(SizedBox(
                            width: 220,
                            child: Text(s.description ?? '-',
                                overflow: TextOverflow.ellipsis),
                          )),
                          DataCell(Text('${s.students}')),
                          DataCell(Text('${s.classes}')),
                          DataCell(StatusPill(
                            label: s.isLocked ? 'Locked' : 'Active',
                            kind: s.isLocked ? StatusPillKind.bad : StatusPillKind.good,
                          )),
                          DataCell(Row(
                            children: [
                              IconButton(
                                icon: const Icon(Icons.edit, size: 18),
                                tooltip: 'Edit',
                                onPressed: () => _showSectionDialog(context, existing: s),
                              ),
                              IconButton(
                                icon: Icon(
                                  s.isLocked ? Icons.lock_open : Icons.lock,
                                  size: 18,
                                  color: s.isLocked ? t.green : t.red,
                                ),
                                tooltip: s.isLocked ? 'Unlock' : 'Lock',
                                onPressed: () => _toggleLock(s),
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

  Future<void> _toggleLock(Section s) async {
    final repo = ref.read(sectionRepositoryProvider);
    final newStatus = s.isLocked ? 'active' : 'locked';
    try {
      await repo.setSectionStatus(id: s.id, status: newStatus);
      ref.invalidate(sectionsProvider);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Failed: $e')));
      }
    }
  }

  void _showSectionDialog(BuildContext context, {Section? existing}) {
    showDialog(
      context: context,
      builder: (_) => _SectionFormDialog(existing: existing),
    ).then((_) => ref.invalidate(sectionsProvider));
  }
}

class _SectionFormDialog extends ConsumerStatefulWidget {
  const _SectionFormDialog({this.existing});
  final Section? existing;

  @override
  ConsumerState<_SectionFormDialog> createState() => _SectionFormDialogState();
}

class _SectionFormDialogState extends ConsumerState<_SectionFormDialog> {
  late final _nameController = TextEditingController(text: widget.existing?.name ?? '');
  late final _descController =
      TextEditingController(text: widget.existing?.description ?? '');
  bool _saving = false;

  @override
  void dispose() {
    _nameController.dispose();
    _descController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.existing != null;
    return AlertDialog(
      title: Text(isEditing ? 'Edit Section' : 'Add Section'),
      content: SizedBox(
        width: 400,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(labelText: 'Section Name'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _descController,
              maxLines: 3,
              decoration: const InputDecoration(labelText: 'Description'),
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
    if (name.isEmpty) return;

    setState(() => _saving = true);
    final repo = ref.read(sectionRepositoryProvider);
    try {
      if (widget.existing != null) {
        await repo.updateSection(
          id: widget.existing!.id,
          name: name,
          description: _descController.text.trim(),
        );
      } else {
        await repo.addSection(name: name, description: _descController.text.trim());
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