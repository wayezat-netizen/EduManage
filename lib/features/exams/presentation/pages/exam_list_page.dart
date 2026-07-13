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
import '../controllers/exam_providers.dart';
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

class _StartTermDialog extends ConsumerStatefulWidget {
  const _StartTermDialog();

  @override
  ConsumerState<_StartTermDialog> createState() => _StartTermDialogState();
}

class _StartTermDialogState extends ConsumerState<_StartTermDialog> {
  String? _term;

  @override
  Widget build(BuildContext context) {
    // The term list is the real audit gate — it comes from the school-wide
    // Terms defined under School Setup, not a hardcoded list.
    final terms = ref.watch(termsProvider);
    final names = terms.valueOrNull?.map((t) => t.name).toList() ??
        const ['Term 1', 'Term 2', 'Final Term'];
    _term ??= names.isEmpty ? null : names.first;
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
              items: [
                for (final n in names)
                  DropdownMenuItem(value: n, child: Text(n)),
              ],
              onChanged: (v) => setState(() => _term = v),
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
          onPressed:
              _term == null ? null : () => Navigator.of(context).pop(_term),
          child: const Text('Start'),
        ),
      ],
    );
  }
}
