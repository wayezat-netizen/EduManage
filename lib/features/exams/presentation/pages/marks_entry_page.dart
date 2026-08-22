/// Marks Entry — pick a curriculum (fixed for Admin's per-system screens, chosen
/// by the Teacher), then an exam, then a subject, and enter each student's mark.
/// Mirrors the attendance marking flow. Shared by Admin and Teacher.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../attendance/presentation/controllers/attendance_providers.dart'
    show teacherClassesProvider;
import '../../../students/presentation/controllers/student_providers.dart'
    as students;
import '../../domain/entities/exam.dart';
import '../../domain/entities/mark.dart';
import '../controllers/exam_list_controller.dart';
import '../controllers/exam_providers.dart';
import '../controllers/marks_entry_controller.dart';
import '../exam_format.dart';

class MarksEntryPage extends ConsumerStatefulWidget {
  const MarksEntryPage({super.key, this.curriculumType});

  /// Fixed curriculum (Admin's Junior/Middle/Board/Cambridge screens). Null lets
  /// the user choose (Teacher's cross-curriculum "Enter Marks").
  final String? curriculumType;

  @override
  ConsumerState<MarksEntryPage> createState() => _MarksEntryPageState();
}

class _MarksEntryPageState extends ConsumerState<MarksEntryPage> {
  late String _curriculum = widget.curriculumType ?? examCurricula.first;
  Exam? _exam;
  String? _subjectId;

  @override
  Widget build(BuildContext context) {
    final fixedCurriculum = widget.curriculumType != null;
    final exams = ref.watch(examListControllerProvider(_curriculum));
    final populatedClasses = ref.watch(students.populatedClassesListProvider);
    final populatedClassIds = populatedClasses.valueOrNull
        ?.map((entry) => entry['id'] as String)
        .toSet();
    // The classes this role may actually enter marks for: the whole school for
    // an admin, only their own assignments for a teacher. Without it the
    // Teacher portal's Enter Marks screen listed every exam in the school, so
    // a teacher could record marks for a class they do not teach.
    final allowedClassIds = ref
        .watch(teacherClassesProvider)
        .valueOrNull
        ?.map((c) => c.id)
        .toSet();
    final rosterExams = exams.whenData(
      (list) => [
        for (final exam in list)
          if ((populatedClassIds?.contains(exam.classId) ?? true) &&
              (allowedClassIds?.contains(exam.classId) ?? true))
            exam,
      ],
    );

    return PageScaffold(
      title: 'Marks Entry',
      subtitle: fixedCurriculum
          ? 'Enter marks for ${curriculumLabel(_curriculum)} exams.'
          : 'Select a class exam and record marks.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Selectors(
            showCurriculum: !fixedCurriculum,
            curriculum: _curriculum,
            exams: rosterExams,
            exam: _exam,
            subjectId: _subjectId,
            onCurriculum: (c) => setState(() {
              _curriculum = c;
              _exam = null;
              _subjectId = null;
            }),
            onExam: (e) => setState(() {
              _exam = e;
              _subjectId = null;
            }),
            onSubject: (s) => setState(() => _subjectId = s),
          ),
          const SizedBox(height: 20),
          if (_exam == null || _subjectId == null)
            // Same reason as Results: with no exams created yet, "pick an
            // exam" is advice the operator cannot act on.
            EmptyState(
              icon: Icons.edit_note_rounded,
              title: (rosterExams.valueOrNull ?? const []).isEmpty
                  ? 'No ${curriculumLabel(_curriculum)} exams yet'
                  : 'Pick an exam and subject',
              message: (rosterExams.valueOrNull ?? const []).isEmpty
                  ? 'Open Examination and press "Start Term Examination" to '
                        'create this term\'s exams for classes with students.'
                  : 'Choose a class exam and a subject to load the roster.',
              action: (rosterExams.valueOrNull ?? const []).isEmpty
                  ? FilledButton.icon(
                      onPressed: () => _startTermExamination(context),
                      icon: const Icon(Icons.play_circle_outline_rounded),
                      label: const Text('Start Term Examination'),
                    )
                  : null,
            )
          else
            _MarksGrid(
              key: ValueKey('${_exam!.id}-$_subjectId'),
              exam: _exam!,
              subjectId: _subjectId!,
            ),
        ],
      ),
    );
  }

  Future<void> _startTermExamination(BuildContext context) async {
    final terms = await ref.read(termsProvider.future);
    if (!context.mounted) return;

    final termName = await showDialog<String>(
      context: context,
      builder: (dialogContext) => SimpleDialog(
        title: const Text('Start Term Examination'),
        children: [
          for (final term in terms)
            SimpleDialogOption(
              onPressed: () => Navigator.of(dialogContext).pop(term.name),
              child: Text(term.name),
            ),
        ],
      ),
    );
    if (termName == null) return;

    final result = await ref
        .read(examListControllerProvider(_curriculum).notifier)
        .startTerm(termName);
    if (!context.mounted) return;
    result.match(
      (failure) => AppSnackbar.error(context, failure.message),
      (created) => AppSnackbar.success(
        context,
        'Created ${created.length} class exam(s). Select an exam to continue.',
      ),
    );
  }
}

class _Selectors extends StatelessWidget {
  const _Selectors({
    required this.showCurriculum,
    required this.curriculum,
    required this.exams,
    required this.exam,
    required this.subjectId,
    required this.onCurriculum,
    required this.onExam,
    required this.onSubject,
  });

  final bool showCurriculum;
  final String curriculum;
  final AsyncValue<List<Exam>> exams;
  final Exam? exam;
  final String? subjectId;
  final ValueChanged<String> onCurriculum;
  final ValueChanged<Exam?> onExam;
  final ValueChanged<String?> onSubject;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Wrap(
        spacing: 16,
        runSpacing: 12,
        children: [
          if (showCurriculum)
            SizedBox(
              width: 180,
              child: DropdownButtonFormField<String>(
                initialValue: curriculum,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Curriculum',
                  isDense: true,
                ),
                items: [
                  for (final c in examCurricula)
                    DropdownMenuItem(value: c, child: Text(curriculumLabel(c))),
                ],
                onChanged: (v) => v == null ? null : onCurriculum(v),
              ),
            ),
          SizedBox(
            width: 240,
            child: exams.when(
              loading: () => const LinearProgressIndicator(),
              error: (e, _) => Text('Error: $e'),
              data: (list) => DropdownButtonFormField<Exam>(
                initialValue: exam,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Exam',
                  isDense: true,
                ),
                hint: const Text('Select exam'),
                items: [
                  for (final e in list)
                    DropdownMenuItem(
                      value: e,
                      child: Text('${e.className} · ${e.termName}'),
                    ),
                ],
                onChanged: onExam,
              ),
            ),
          ),
          SizedBox(
            width: 200,
            child: DropdownButtonFormField<String>(
              initialValue: subjectId,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Subject',
                isDense: true,
              ),
              hint: const Text('Select subject'),
              items: [
                if (exam != null)
                  for (final s in exam!.subjects)
                    DropdownMenuItem(
                      value: s.subjectId,
                      child: Text(s.subjectName),
                    ),
              ],
              onChanged: exam == null ? null : onSubject,
            ),
          ),
        ],
      ),
    );
  }
}

class _MarksGrid extends ConsumerStatefulWidget {
  const _MarksGrid({super.key, required this.exam, required this.subjectId});

  final Exam exam;
  final String subjectId;

  @override
  ConsumerState<_MarksGrid> createState() => _MarksGridState();
}

class _MarksGridState extends ConsumerState<_MarksGrid> {
  final _controllers = <String, TextEditingController>{};
  final _names = <String, String>{};
  bool _built = false;
  bool _saving = false;

  /// Read during build, so a [subjectId] the exam no longer carries (its
  /// subject list was edited after this page opened) must not throw — fall
  /// back to the conventional 100-mark paper.
  double get _maxMarks => widget.exam.subjects
      .where((s) => s.subjectId == widget.subjectId)
      .map((s) => s.maxMarks)
      .firstOrNull ??
      100;

  void _buildControllers(List<Mark> grid) {
    for (final c in _controllers.values) {
      c.dispose();
    }
    _controllers.clear();
    _names.clear();
    for (final m in grid) {
      _controllers[m.studentId] = TextEditingController(
        text: m.marksObtained == null ? '' : formatMarks(m.marksObtained!),
      );
      _names[m.studentId] = m.studentName;
    }
    _built = true;
  }

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final marks = [
      for (final entry in _controllers.entries)
        Mark(
          examId: widget.exam.id,
          studentId: entry.key,
          studentName: _names[entry.key] ?? '',
          subjectId: widget.subjectId,
          marksObtained: double.tryParse(entry.value.text.trim()),
        ),
    ];
    final result = await ref.read(markRepositoryProvider).saveMarks(marks);
    if (!mounted) return;
    setState(() => _saving = false);
    // Recompute downstream results/report cards.
    ref.invalidate(examResultsProvider(widget.exam));
    result.match(
      (failure) => AppSnackbar.error(context, failure.message),
      (_) => AppSnackbar.success(context, 'Marks saved.'),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final gridAsync = ref.watch(
      marksGridProvider((
        examId: widget.exam.id,
        classId: widget.exam.classId,
        subjectId: widget.subjectId,
      )),
    );

    return gridAsync.when(
      loading: () => const Padding(
        padding: EdgeInsets.only(top: 40),
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => Text('Could not load roster: $e'),
      data: (grid) {
        if (!_built) _buildControllers(grid);
        return AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Out of ${formatMarks(_maxMarks)}',
                    style: TextStyle(color: t.gray, fontSize: 13),
                  ),
                  FilledButton.icon(
                    onPressed: _saving ? null : _save,
                    icon: _saving
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.save_rounded, size: 18),
                    label: const Text('Save'),
                  ),
                ],
              ),
              const Divider(height: 24),
              for (var i = 0; i < grid.length; i++) ...[
                if (i > 0) const Divider(height: 20),
                _MarkRow(
                  name: grid[i].studentName,
                  controller: _controllers[grid[i].studentId]!,
                  maxMarks: _maxMarks,
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _MarkRow extends StatelessWidget {
  const _MarkRow({
    required this.name,
    required this.controller,
    required this.maxMarks,
  });

  final String name;
  final TextEditingController controller;
  final double maxMarks;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return Row(
      children: [
        Expanded(
          child: Text(
            name,
            style: TextStyle(color: t.text, fontWeight: FontWeight.w500),
          ),
        ),
        SizedBox(
          width: 110,
          child: TextField(
            controller: controller,
            textAlign: TextAlign.center,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(isDense: true, hintText: '—'),
          ),
        ),
      ],
    );
  }
}
