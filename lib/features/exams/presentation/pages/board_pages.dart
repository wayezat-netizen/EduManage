/// Board (SSC/HSSC) management pages (audit §B.3): Board Groups (list + add +
/// lock), Add Board Exam (creates an Exam tagged with group/exam-type), and
/// Student Registry (assign students to a board group for a year, with the
/// mark-deletion warning on group change). Result Entry/Results reuse the shared
/// MarksEntry/Results pages, filtered by curriculum.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../attendance/data/repositories/mock/mock_attendance_data.dart'
    as roster;
import '../../domain/entities/board.dart';
import '../controllers/exam_providers.dart';

class BoardGroupsPage extends ConsumerWidget {
  const BoardGroupsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final groups = ref.watch(boardGroupsProvider);
    return PageScaffold(
      title: 'Board Groups',
      subtitle: 'Curriculum streams (Pre-Medical, ICS, …) per class type.',
      action: FilledButton.icon(
        onPressed: () => _add(context, ref),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Board Group'),
      ),
      child: AsyncView<List<BoardGroup>>(
        value: groups,
        refresh: boardGroupsProvider,
        emptyIcon: Icons.workspace_premium_rounded,
        emptyTitle: 'No board groups',
        builder: (list) => AppDataTable<BoardGroup>(
          rows: list,
          columns: [
            AppColumn(label: 'Name', cell: (g) => Text(g.name)),
            AppColumn(label: 'Group Type', cell: (g) => Text(g.groupType)),
            AppColumn(label: 'Class Type', cell: (g) => Text(g.classType)),
            AppColumn(
              label: 'Locked',
              cell: (g) => Text(g.locked ? 'Yes' : 'No'),
            ),
            AppColumn(
              label: '',
              cell: (g) => TextButton(
                onPressed: () async {
                  await ref.read(boardRepositoryProvider).toggleLock(g.id);
                  ref.invalidate(boardGroupsProvider);
                },
                child: Text(g.locked ? 'Unlock' : 'Lock'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _add(BuildContext context, WidgetRef ref) async {
    await AppFormDialog.show(
      context,
      title: 'Add Board Group',
      fields: [
        const TextSpec('name', 'Group Name', required: true),
        DropdownSpec(
          'groupType',
          'Group Type',
          required: true,
          items: [for (final v in BoardGroupType.values) (v, v)],
        ),
        DropdownSpec(
          'classType',
          'Class Type',
          required: true,
          items: [for (final v in BoardClassType.values) (v, v)],
        ),
      ],
      initialValues: {
        'name': '',
        'groupType': BoardGroupType.values.first,
        'classType': BoardClassType.values.first,
      },
      submitLabel: 'Add',
      successMessage: 'Board group added.',
      onSubmit: (values) async {
        await ref
            .read(boardRepositoryProvider)
            .addGroup(
              name: (values['name'] as String).trim(),
              groupType: values['groupType'] as String,
              classType: values['classType'] as String,
            );
        ref.invalidate(boardGroupsProvider);
      },
    );
  }
}

class AddBoardExamPage extends ConsumerStatefulWidget {
  const AddBoardExamPage({super.key});

  @override
  ConsumerState<AddBoardExamPage> createState() => _AddBoardExamPageState();
}

class _AddBoardExamPageState extends ConsumerState<AddBoardExamPage> {
  final _name = TextEditingController();
  final _desc = TextEditingController();
  String _examType = BoardExamType.values.first;
  String? _groupId;

  @override
  void dispose() {
    _name.dispose();
    _desc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final groups = ref.watch(boardGroupsProvider);
    return PageScaffold(
      title: 'Add Board Exam',
      subtitle:
          'Create a board exam for a group (Assessment, Grand, Pre Board…).',
      child: AppCard(
        child: groups.when(
          loading: () => const LinearProgressIndicator(),
          error: (e, _) => Text('Could not load groups: $e'),
          data: (list) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _dd(
                'Exam Type',
                _examType,
                BoardExamType.values,
                (v) => setState(() => _examType = v),
              ),
              DropdownButtonFormField<String>(
                initialValue: _groupId,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Board Group'),
                items: [
                  for (final g in list)
                    DropdownMenuItem(
                      value: g.id,
                      child: Text('${g.name} (${g.classType})'),
                    ),
                ],
                onChanged: (v) => setState(() => _groupId = v),
              ),
              TextField(
                controller: _name,
                decoration: const InputDecoration(labelText: 'Exam Name'),
              ),
              TextField(
                controller: _desc,
                decoration: const InputDecoration(labelText: 'Description'),
              ),
              const SizedBox(height: 16),
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton.icon(
                  onPressed: (_groupId == null || _name.text.trim().isEmpty)
                      ? null
                      : () => _create(list),
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Create Board Exam'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _create(List<BoardGroup> groups) async {
    final group = groups.firstWhere((g) => g.id == _groupId);
    final subjects = await ref
        .read(subjectCatalogRepositoryProvider)
        .fetchSubjects(CurriculumType.board);
    await ref
        .read(examRepositoryProvider)
        .createExam(
          curriculumType: CurriculumType.board,
          classId: group.classType,
          className: '${group.name} — ${group.classType}',
          termName: 'Board',
          name: _name.text.trim(),
          subjects: subjects,
          boardGroupId: group.id,
          examType: _examType,
        );
    if (!mounted) return;
    _name.clear();
    _desc.clear();
    AppSnackbar.success(context, 'Board exam created.');
  }
}

class StudentRegistryPage extends ConsumerWidget {
  const StudentRegistryPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final registry = ref.watch(boardRegistryProvider);
    return PageScaffold(
      title: 'Student Registry',
      subtitle: 'Assign board students into a group for the academic year.',
      action: FilledButton.icon(
        onPressed: () => _assign(context, ref),
        icon: const Icon(Icons.person_add_rounded),
        label: const Text('Register Student'),
      ),
      child: AsyncView<List<BoardRegistryEntry>>(
        value: registry,
        refresh: boardRegistryProvider,
        emptyIcon: Icons.app_registration_rounded,
        emptyTitle: 'No students registered',
        builder: (list) {
          final groupNames = {
            for (final g
                in ref.watch(boardGroupsProvider).valueOrNull ?? const [])
              g.id: g.name,
          };
          return AppDataTable<BoardRegistryEntry>(
            rows: list,
            columns: [
              AppColumn(label: 'Student', cell: (e) => Text(e.studentName)),
              AppColumn(
                label: 'Board Group',
                cell: (e) => Text(groupNames[e.boardGroupId] ?? e.boardGroupId),
              ),
              AppColumn(label: 'Year', cell: (e) => Text(e.academicYearId)),
            ],
          );
        },
      ),
    );
  }

  Future<void> _assign(BuildContext context, WidgetRef ref) async {
    final groups = ref.read(boardGroupsProvider).valueOrNull ?? const [];
    final years = ref.read(academicYearsProvider).valueOrNull ?? const [];
    if (groups.isEmpty || years.isEmpty) return;
    // Board students come from the shared roster's board classes.
    final boardClassIds = roster.seedClasses
        .where((c) => c.curriculumType == CurriculumType.board)
        .map((c) => c.id)
        .toSet();
    final students = [
      for (final entry in roster.seedRosters().entries)
        if (boardClassIds.contains(entry.key)) ...entry.value,
    ];
    if (students.isEmpty) return;

    String studentId = students.first.studentId;
    String groupId = groups.first.id;
    final yearId = years
        .firstWhere((y) => y.current, orElse: () => years.first)
        .id;

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AppDialog(
          title: 'Register Student',
          width: 360,
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: studentId,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Student'),
                items: [
                  for (final s in students)
                    DropdownMenuItem(
                      value: s.studentId,
                      child: Text(s.studentName),
                    ),
                ],
                onChanged: (v) => setLocal(() => studentId = v ?? studentId),
              ),
              DropdownButtonFormField<String>(
                initialValue: groupId,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Board Group'),
                items: [
                  for (final g in groups)
                    DropdownMenuItem(value: g.id, child: Text(g.name)),
                ],
                onChanged: (v) => setLocal(() => groupId = v ?? groupId),
              ),
              const SizedBox(height: 8),
              const Text(
                'Note: changing a student\'s group deletes their entered '
                'marks for the selected academic year.',
                style: TextStyle(fontSize: 12),
              ),
            ],
          ),
          actions: [
            AppButton(
              label: 'Cancel',
              variant: AppButtonVariant.text,
              onPressed: () => Navigator.pop(ctx, false),
            ),
            AppButton(
              label: 'Register',
              onPressed: () => Navigator.pop(ctx, true),
            ),
          ],
        ),
      ),
    );
    if (ok != true) return;
    final student = students.firstWhere((s) => s.studentId == studentId);
    if (!context.mounted) return;
    await ref
        .read(boardRepositoryProvider)
        .registerStudent(
          studentId: studentId,
          studentName: student.studentName,
          boardGroupId: groupId,
          academicYearId: yearId,
          onGroupChanged: () => AppSnackbar.warning(
            context,
            'Group changed — previously entered marks for this year were deleted.',
          ),
        );
    ref.invalidate(boardRegistryProvider);
  }
}

Widget _dd(
  String label,
  String value,
  List<String> values,
  ValueChanged<String> onChanged,
) => DropdownButtonFormField<String>(
  initialValue: value,
  isExpanded: true,
  decoration: InputDecoration(labelText: label),
  items: [for (final v in values) DropdownMenuItem(value: v, child: Text(v))],
  onChanged: (v) => onChanged(v ?? value),
);
