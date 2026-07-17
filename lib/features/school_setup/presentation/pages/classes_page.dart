import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/widgets.dart';
import '../controllers/class_providers.dart';
import '../controllers/section_providers.dart';
import '../../domain/entities/school_class.dart';
import '../widgets/pretty_card.dart';
import 'package:intl/intl.dart';

const _classTypeOptions = <String>[
  'Nursery',
  'Prep',
  'Class 1',
  'Class 2',
  'Class 3',
  'Class 4',
  'Class 5',
  'Class 6',
  'Class 7',
  'Class 8',
  'Class 9',
  'Class 10',
];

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
    final sections = ref.watch(sectionsProvider).valueOrNull ?? const [];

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
                onChanged: (v) =>
                    setState(() => _query = v.trim().toLowerCase()),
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
                    final haystack =
                        '${c.name} ${c.sectionName ?? ''} ${c.classType ?? ''}'
                            .toLowerCase();
                    return haystack.contains(_query);
                  }).toList();

                  if (filtered.isEmpty) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 40),
                      child: Center(
                        child: Text(
                          'No classes found.',
                          style: TextStyle(color: t.gray),
                        ),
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
                        DataColumn(label: Text('Department')),
                        DataColumn(label: Text('Description')),
                        DataColumn(label: Text('Teacher')),
                        DataColumn(label: Text('Capacity')),
                        DataColumn(label: Text('Added Date')),
                        DataColumn(label: Text('Status')),
                        DataColumn(label: Text('Actions')),
                      ],
                      rows: filtered.map((c) {
                        return DataRow(
                          cells: [
                            DataCell(
                              Text(
                                c.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            DataCell(Text(sections.where((s) => s.id == c.sectionId).isEmpty ? '-' : sections.firstWhere((s) => s.id == c.sectionId).name)),
                            DataCell(Text(c.department ?? '-')),
                            DataCell(Text(c.description ?? '-')),
                            DataCell(Text(DateFormat('dd MMM yyyy, h:mm a').format(c.createdAt))),
                            DataCell(Text(c.isLocked ? 'Locked' : 'Active')),
                            DataCell(
                              Row(
                                children: [
                                  IconButton(
                                    icon: const Icon(Icons.edit, size: 18),
                                    tooltip: 'Edit',
                                    onPressed: () =>
                                        _showClassDialog(context, existing: c),
                                  ),
                                  IconButton(
                                    icon: Icon(c.isLocked ? Icons.lock_open_outlined : Icons.lock_outline, size: 18),
                                    tooltip: c.isLocked ? 'Unlock' : 'Lock',
                                    onPressed: () async {
                                      await ref.read(classRepositoryProvider).updateClass(
                                        id: c.id, name: c.name, sectionId: c.sectionId,
                                        classType: c.classType, teacherId: c.teacherId,
                                        totalWeekDays: c.totalWeekDays, capacity: c.capacity,
                                        description: c.description, department: c.department,
                                        status: c.isLocked ? 'active' : 'locked',
                                      );
                                      ref.invalidate(classesProvider);
                                    },
                                  ),
                                  IconButton(
                                    icon: Icon(
                                      Icons.delete,
                                      size: 18,
                                      color: t.red,
                                    ),
                                    tooltip: 'Delete',
                                    onPressed: () => _confirmDelete(context, c),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        );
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
    showDialog<void>(
      context: context,
      builder: (_) => _ClassFormDialog(existing: existing),
    );
  }

  Future<void> _confirmDelete(BuildContext context, SchoolClass c) async {
    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Delete Class',
      message: 'Remove "${c.name}"? This cannot be undone.',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!confirmed) return;

    try {
      await ref.read(classRepositoryProvider).deleteClass(c.id);
      ref.invalidate(classesProvider);
    } catch (e) {
      if (context.mounted) AppSnackbar.error(context, 'Failed: $e');
    }
  }
}

class _ClassFormDialog extends ConsumerWidget {
  const _ClassFormDialog({this.existing});

  final SchoolClass? existing;

  bool get _isEditing => existing != null;

  List<AppFormFieldSpec> _fields(
    AsyncValue<List<(Object, String)>> sectionsAsync,
    AsyncValue<List<(Object, String)>> teachersAsync,
  ) => [
    const TextSpec('name', 'Class Name', required: true),
    DropdownSpec(
      'sectionId',
      'Section',
      required: true,
      itemsAsync: sectionsAsync,
    ),
    DropdownSpec(
      'department',
      'Department',
      required: true,
      items: const [
        ('Junior', 'Junior'), ('Middle', 'Middle'), ('Board', 'Board'),
        ('Cambridge', 'Cambridge'),
      ],
    ),
    DropdownSpec(
      'classType',
      'Class Type',
      required: true,
      items: [for (final c in _classTypeOptions) (c, c)],
    ),
    DropdownSpec(
      'teacherId',
      'Teacher',
      required: true,
      itemsAsync: teachersAsync,
    ),
    DropdownSpec(
      'totalWeekDays',
      'Total Week days',
      required: true,
      items: [for (final d in List.generate(7, (i) => i + 1)) (d, '$d')],
    ),
    TextSpec(
      'capacity',
      'Class Capacity',
      keyboardType: TextInputType.number,
      validator: (text) {
        final n = int.tryParse(text);
        return (n == null || n <= 0) ? 'Enter a valid number' : null;
      },
    ),
    const TextSpec('description', 'Class Description', maxLines: 3),
  ];

  Map<String, dynamic> get _initialValues => {
    'name': existing?.name ?? '',
    'sectionId': existing?.sectionId,
    'classType': existing?.classType,
    'teacherId': existing?.teacherId,
    'totalWeekDays': existing?.totalWeekDays,
    'capacity': existing?.capacity?.toString() ?? '',
    'description': existing?.description ?? '',
    'department': existing?.department,
  };

  Future<void> _onSubmit(WidgetRef ref, Map<String, dynamic> v) async {
    final repo = ref.read(classRepositoryProvider);
    final capacity = int.tryParse(v['capacity'] as String? ?? '');
    final description = (v['description'] as String? ?? '').trim();
    final name = (v['name'] as String).trim();
    final sectionId = v['sectionId'] as String;
    final classType = v['classType'] as String?;
    final teacherId = v['teacherId'] as String?;
    final totalWeekDays = v['totalWeekDays'] as int?;
    final department = v['department'] as String?;

    if (_isEditing) {
      await repo.updateClass(
        id: existing!.id,
        name: name,
        sectionId: sectionId,
        classType: classType,
        teacherId: teacherId,
        totalWeekDays: totalWeekDays,
        capacity: capacity,
        description: description.isEmpty ? null : description,
        department: department,
      );
    } else {
      await repo.addClass(
        name: name,
        sectionId: sectionId,
        classType: classType,
        teacherId: teacherId,
        totalWeekDays: totalWeekDays,
        capacity: capacity,
        description: description.isEmpty ? null : description,
        department: department,
      );
    }
    ref.invalidate(classesProvider);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sectionsAsync = ref
        .watch(sectionsProvider)
        .whenData((rows) => [for (final r in rows) (r.id, r.name)]);
    final teachersAsync = ref
        .watch(classTeachersProvider)
        .whenData(
          (rows) => [
            for (final row in rows)
              (row['id'] as String, row['full_name'] as String),
          ],
        );

    return AppFormDialog(
      title: _isEditing ? 'Edit Class' : 'Add Class',
      fields: _fields(sectionsAsync, teachersAsync),
      initialValues: _initialValues,
      submitLabel: _isEditing ? 'Update' : 'Add',
      successMessage: _isEditing ? 'Class updated.' : 'Class added.',
      onSubmit: (values) => _onSubmit(ref, values),
    );
  }
}
