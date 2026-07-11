/// Examination screen for one curriculum (Junior / Middle / Board / Cambridge).
/// Lists the term exams generated for that curriculum's classes, and hosts the
/// "Start Term Examination" action that creates per-class exam records.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/widgets.dart';
import '../../domain/entities/exam.dart';
import '../controllers/exam_list_controller.dart';
import '../exam_format.dart';

class ExamListPage extends ConsumerWidget {
  const ExamListPage({super.key, required this.curriculumType});

  final String curriculumType;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final exams = ref.watch(examListControllerProvider(curriculumType));
    final label = curriculumLabel(curriculumType);
    return PageScaffold(
      title: '$label Examination',
      subtitle: 'Term exams for every $label class.',
      action: FilledButton.icon(
        onPressed: () => _startTerm(context, ref),
        icon: const Icon(Icons.play_circle_outline_rounded),
        label: const Text('Start Term Examination'),
      ),
      child: AsyncView<List<Exam>>(
        value: exams,
        refresh: examListControllerProvider(curriculumType),
        emptyIcon: Icons.assignment_rounded,
        emptyTitle: 'No exams yet',
        emptyMessage: 'Start a term examination to generate class exams.',
        builder: (list) => AppDataTable<Exam>(
          rows: list,
          initialSortColumn: 0,
          columns: [
            AppColumn(
              label: 'Class',
              cell: (e) => Text(e.className),
              sortBy: (e) => e.className,
            ),
            AppColumn(
              label: 'Term',
              cell: (e) => Text(e.termName),
              sortBy: (e) => e.termName,
            ),
            AppColumn(label: 'Exam', cell: (e) => Text(e.name)),
            AppColumn(
              label: 'Subjects',
              numeric: true,
              cell: (e) => Text('${e.subjects.length}'),
            ),
            AppColumn(
              label: 'Status',
              cell: (e) => StatusBadge(
                e.locked ? 'Locked' : 'Open',
                tone: e.locked ? BadgeTone.neutral : BadgeTone.info,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _startTerm(BuildContext context, WidgetRef ref) async {
    final termName = await showDialog<String>(
      context: context,
      builder: (_) => const _StartTermDialog(),
    );
    if (termName == null || termName.isEmpty) return;
    final result = await ref
        .read(examListControllerProvider(curriculumType).notifier)
        .startTerm(termName);
    if (!context.mounted) return;
    final t = Theme.of(context).extension<AppTokens>()!;
    result.match(
      (failure) => ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(failure.message), backgroundColor: t.amber),
      ),
      (created) => ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Started $termName for ${created.length} class(es).'),
          backgroundColor: t.green,
        ),
      ),
    );
  }
}

class _StartTermDialog extends StatefulWidget {
  const _StartTermDialog();

  @override
  State<_StartTermDialog> createState() => _StartTermDialogState();
}

class _StartTermDialogState extends State<_StartTermDialog> {
  final _controller = TextEditingController();
  String _term = 'Term 1';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Start Term Examination'),
      content: SizedBox(
        width: 360,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Generates one exam per class in this curriculum for the term.',
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: _term,
              decoration: const InputDecoration(labelText: 'Term', isDense: true),
              items: const [
                DropdownMenuItem(value: 'Term 1', child: Text('Term 1')),
                DropdownMenuItem(value: 'Term 2', child: Text('Term 2')),
                DropdownMenuItem(value: 'Final Term', child: Text('Final Term')),
              ],
              onChanged: (v) => setState(() => _term = v ?? 'Term 1'),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_term),
          child: const Text('Start'),
        ),
      ],
    );
  }
}
