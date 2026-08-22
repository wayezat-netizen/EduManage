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
import '../../domain/entities/board.dart';
import '../controllers/exam_providers.dart';
import '../controllers/exam_list_controller.dart';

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
            AppColumn(
              label: 'Name',
              cell: (g) => NameCell(
                g.name,
                subtitle: g.groupType,
                icon: Icons.workspace_premium_rounded,
              ),
            ),
            AppColumn(label: 'Class Type', cell: (g) => TagCell(g.classType)),
            AppColumn(
              label: 'Status',
              // A locked group is a state, not a yes/no field — the same badge
              // the exam list uses for exactly the same idea.
              cell: (g) => StatusBadge(
                g.locked ? 'Locked' : 'Open',
                tone: g.locked ? BadgeTone.neutral : BadgeTone.info,
              ),
            ),
            AppColumn(
              label: '',
              cell: (g) => RowActions([
                RowAction(
                  icon: g.locked
                      ? Icons.lock_open_rounded
                      : Icons.lock_outline_rounded,
                  tooltip: g.locked ? 'Unlock group' : 'Lock group',
                  onPressed: () => guardedAction(
                    context,
                    () async {
                      await ref.read(boardRepositoryProvider).toggleLock(g.id);
                      ref.invalidate(boardGroupsProvider);
                    },
                    failureMessage: 'Could not change the lock',
                  ),
                ),
              ]),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _add(BuildContext context, WidgetRef ref) async {
    await AppFormPage.push(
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
        // The app's own field widgets, not bare Material ones: these carry the
        // shared label/'*'/spacing treatment every other form in the app uses,
        // so this page stopped being the one that looked unstyled.
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppDropdownField<String>(
              label: 'Exam Type',
              value: _examType,
              items: [for (final v in BoardExamType.values) (v, v)],
              onChanged: (v) => setState(() => _examType = v ?? _examType),
              required: true,
            ),
            const SizedBox(height: 16),
            AppDropdownField<String>(
              label: 'Board Group',
              value: _groupId,
              itemsAsync: groups.whenData(
                (list) => [
                  for (final g in list) (g.id, '${g.name} (${g.classType})'),
                ],
              ),
              onChanged: (v) => setState(() => _groupId = v),
              required: true,
            ),
            const SizedBox(height: 16),
            AppTextField(
              label: 'Exam Name',
              controller: _name,
              required: true,
              // Rebuild so the Create button enables the moment a name is
              // typed — before, it stayed greyed out until some other input
              // happened to rebuild the page.
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 16),
            AppTextField(label: 'Description', controller: _desc, maxLines: 2),
            const SizedBox(height: 24),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton.icon(
                onPressed:
                    (_groupId == null ||
                        _name.text.trim().isEmpty ||
                        groups.valueOrNull == null)
                    ? null
                    : () => _create(groups.value!),
                icon: const Icon(Icons.add_rounded),
                label: const Text('Create Board Exam'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _create(List<BoardGroup> groups) async {
    final group = groups.where((g) => g.id == _groupId).firstOrNull;
    if (group == null) {
      AppSnackbar.error(context, 'Pick a board group first.');
      return;
    }
    final subjects = await ref
        .read(subjectCatalogRepositoryProvider)
        .fetchSubjects(CurriculumType.board);
    final result = await ref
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
    // createExam reports failure as a Left — reporting success regardless would
    // tell the operator an exam exists when none was written.
    result.match((failure) => AppSnackbar.error(context, failure.message), (_) {
      _name.clear();
      _desc.clear();
      // Refresh the Board exam list so the new exam is actually visible.
      ref.invalidate(examListControllerProvider(CurriculumType.board));
      AppSnackbar.success(context, 'Board exam created.');
    });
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
              AppColumn(
                label: 'Student',
                cell: (e) =>
                    NameCell(e.studentName, icon: Icons.person_rounded),
              ),
              AppColumn(
                label: 'Board Group',
                cell: (e) =>
                    TagCell(groupNames[e.boardGroupId] ?? e.boardGroupId),
              ),
              AppColumn(
                label: 'Year',
                cell: (e) => ValueCell(e.academicYearId),
              ),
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
    // Board students come from the school's real board classes. This used to
    // read the offline roster seed, so the registry offered pupils who are not
    // enrolled and offered none of the ones who are.
    final students =
        await ref.read(curriculumStudentsProvider(CurriculumType.board).future);
    if (students.isEmpty) {
      if (context.mounted) {
        AppSnackbar.warning(
          context,
          'No students are enrolled in a Board class yet.',
        );
      }
      return;
    }
    if (!context.mounted) return;

    String studentId = students.first.id;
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
              AppDropdownField<String>(
                label: 'Student',
                value: studentId,
                items: [for (final s in students) (s.id, s.name)],
                onChanged: (v) => setLocal(() => studentId = v ?? studentId),
                required: true,
              ),
              const SizedBox(height: 16),
              AppDropdownField<String>(
                label: 'Board Group',
                value: groupId,
                items: [for (final g in groups) (g.id, g.name)],
                onChanged: (v) => setLocal(() => groupId = v ?? groupId),
                required: true,
              ),
              const SizedBox(height: 16),
              // A destructive side effect deserves the app's warning banner,
              // not 12px grey prose that reads as a footnote.
              const AlertBanner(
                icon: Icons.warning_amber_rounded,
                title: 'Changing the group clears marks',
                message:
                    'Marks already entered for this student in the selected '
                    'academic year will be deleted.',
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
    final student = students.firstWhere((s) => s.id == studentId);
    if (!context.mounted) return;
    await ref
        .read(boardRepositoryProvider)
        .registerStudent(
          studentId: studentId,
          studentName: student.name,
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
