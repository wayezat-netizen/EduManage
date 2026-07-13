import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_tokens.dart';
import '../controllers/section_providers.dart';

class SectionsPage extends ConsumerWidget {
  const SectionsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final sectionsAsync = ref.watch(sectionsProvider);

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Sections',
                      style: TextStyle(
                          fontSize: 24, fontWeight: FontWeight.bold, color: t.text)),
                  const SizedBox(height: 4),
                  Text('Click a section to review its classes',
                      style: TextStyle(color: t.gray)),
                ],
              ),
              FilledButton.icon(
                onPressed: () => _showAddSectionDialog(context, ref),
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Add Section'),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Expanded(
            child: sectionsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, _) =>
                  Center(child: Text('Failed to load sections: $err', style: TextStyle(color: t.red))),
              data: (sections) => Container(
                decoration: BoxDecoration(
                  color: t.surface,
                  borderRadius: BorderRadius.circular(t.radius),
                  border: Border.all(color: t.border),
                ),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: DataTable(
                    headingTextStyle: TextStyle(
                      color: t.gray,
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                    dataTextStyle: TextStyle(color: t.text, fontSize: 13),
                    columns: const [
                      DataColumn(label: Text('SECTION')),
                      DataColumn(label: Text('STUDENTS')),
                      DataColumn(label: Text('CLASSES')),
                      DataColumn(label: Text('STATUS')),
                      DataColumn(label: Text('ACTION')),
                    ],
                    rows: sections.map((s) {
                      return DataRow(
                        cells: [
                          DataCell(Text(s.name)),
                          DataCell(Text('${s.students}')),
                          DataCell(Text('${s.classes}')),
                          DataCell(_StatusPill(status: s.status)),
                          DataCell(
                            OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: t.royal,
                                side: BorderSide(color: t.border),
                              ),
                              onPressed: () {
                                // TODO: go_router push to classes filtered by this section
                              },
                              child: const Text('Manage'),
                            ),
                          ),
                        ],
                      );
                    }).toList(),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showAddSectionDialog(BuildContext context, WidgetRef ref) {
    final nameController = TextEditingController();
    final descController = TextEditingController();

    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Add Section'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: const InputDecoration(labelText: 'Section name'),
            ),
            TextField(
              controller: descController,
              decoration: const InputDecoration(labelText: 'Description'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              final repo = ref.read(sectionRepositoryProvider);
              await repo.addSection(
                name: nameController.text.trim(),
                description: descController.text.trim(),
              );
              ref.invalidate(sectionsProvider);
              if (dialogContext.mounted) Navigator.pop(dialogContext);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final isActive = status == 'active';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: isActive ? t.greenLt : t.redLt,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        isActive ? 'Active' : 'Locked',
        style: TextStyle(
          color: isActive ? t.green : t.red,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}