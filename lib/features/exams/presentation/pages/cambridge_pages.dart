/// Cambridge (O/A Level) pages (audit §B.3): Start Cambridge Exam (create an
/// exam tagged with Cambridge's own exam-type vocabulary) and Add Students (the
/// genuine Student × Subject enrollment mapping). Subjects reuse the shared
/// SubjectCatalogPage; Annual Results reuse the shared AnnualResultsPage.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../attendance/data/repositories/mock/mock_attendance_data.dart'
    as roster;
import '../../domain/entities/enrichment.dart';
import '../controllers/exam_providers.dart';

/// Cambridge exam-type vocabulary (audit §B.3 — differs from Board/Middle).
const _cambridgeExamTypes = <String>[
  'Quiz',
  'Week',
  'Mock',
  'Final Term Result',
  'Monthly',
];

class StartCambridgeExamPage extends ConsumerStatefulWidget {
  const StartCambridgeExamPage({super.key});

  @override
  ConsumerState<StartCambridgeExamPage> createState() =>
      _StartCambridgeExamPageState();
}

class _StartCambridgeExamPageState
    extends ConsumerState<StartCambridgeExamPage> {
  final _name = TextEditingController();
  String _examType = _cambridgeExamTypes.first;
  String? _classId;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cambridgeClasses = roster.seedClasses
        .where((c) => c.curriculumType == CurriculumType.cambridge)
        .toList();
    return PageScaffold(
      title: 'Start Cambridge Exam',
      subtitle: 'Create a Cambridge exam (Quiz / Week / Mock / Final Term / Monthly).',
      child: AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DropdownButtonFormField<String>(
              initialValue: _examType,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Exam Type'),
              items: [
                for (final t in _cambridgeExamTypes)
                  DropdownMenuItem(value: t, child: Text(t)),
              ],
              onChanged: (v) => setState(() => _examType = v ?? _examType),
            ),
            DropdownButtonFormField<String>(
              initialValue: _classId,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Class'),
              items: [
                for (final c in cambridgeClasses)
                  DropdownMenuItem(value: c.id, child: Text(c.name)),
              ],
              onChanged: (v) => setState(() => _classId = v),
            ),
            TextField(
              controller: _name,
              decoration: const InputDecoration(labelText: 'Exam Name'),
            ),
            const SizedBox(height: 16),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton.icon(
                onPressed: _classId == null ? null : _create,
                icon: const Icon(Icons.add_rounded),
                label: const Text('Create Cambridge Exam'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _create() async {
    final cls = roster.seedClasses.firstWhere((c) => c.id == _classId);
    final messenger = ScaffoldMessenger.of(context);
    final subjects = await ref
        .read(subjectCatalogRepositoryProvider)
        .fetchSubjects(CurriculumType.cambridge);
    await ref.read(examRepositoryProvider).createExam(
          curriculumType: CurriculumType.cambridge,
          classId: cls.id,
          className: cls.name,
          termName: 'Cambridge',
          name: _name.text.trim().isEmpty ? _examType : _name.text.trim(),
          subjects: subjects,
          examType: _examType,
        );
    if (!mounted) return;
    _name.clear();
    messenger.showSnackBar(
      const SnackBar(content: Text('Cambridge exam created.')),
    );
  }
}

class CambridgeAddStudentsPage extends ConsumerWidget {
  const CambridgeAddStudentsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final enrollments = ref.watch(cambridgeEnrollmentsProvider);
    return PageScaffold(
      title: 'Cambridge — Add Students',
      subtitle: 'Enrol students into Cambridge subjects (student × subject).',
      action: FilledButton.icon(
        onPressed: () => _enroll(context, ref),
        icon: const Icon(Icons.person_add_rounded),
        label: const Text('Enrol Student'),
      ),
      child: AsyncView<List<CambridgeEnrollment>>(
        value: enrollments,
        refresh: cambridgeEnrollmentsProvider,
        emptyIcon: Icons.school_rounded,
        emptyTitle: 'No enrollments yet',
        builder: (list) => AppDataTable<CambridgeEnrollment>(
          rows: list,
          columns: [
            AppColumn(label: 'Student', cell: (e) => Text(e.studentName)),
            AppColumn(label: 'Subject', cell: (e) => Text(e.subjectName)),
            AppColumn(label: 'Class Type', cell: (e) => Text(e.classType)),
            AppColumn(
              label: '',
              cell: (e) => IconButton(
                tooltip: 'Remove',
                icon: const Icon(Icons.delete_outline_rounded, size: 18),
                onPressed: () async {
                  await ref.read(cambridgeRepositoryProvider).unenroll(e.id);
                  ref.invalidate(cambridgeEnrollmentsProvider);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _enroll(BuildContext context, WidgetRef ref) async {
    final subjects = await ref
        .read(subjectCatalogRepositoryProvider)
        .fetchSubjects(CurriculumType.cambridge);
    final years = ref.read(academicYearsProvider).valueOrNull ?? const [];
    if (subjects.isEmpty || years.isEmpty || !context.mounted) return;

    final cambridgeClassIds = roster.seedClasses
        .where((c) => c.curriculumType == CurriculumType.cambridge)
        .map((c) => c.id)
        .toSet();
    final students = [
      for (final entry in roster.seedRosters().entries)
        if (cambridgeClassIds.contains(entry.key)) ...entry.value,
    ];
    if (students.isEmpty) return;

    String studentId = students.first.studentId;
    String subjectId = subjects.first.subjectId;
    final yearId =
        years.firstWhere((y) => y.current, orElse: () => years.first).id;

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: const Text('Enrol Student'),
          content: SizedBox(
            width: 360,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: studentId,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Student'),
                  items: [
                    for (final s in students)
                      DropdownMenuItem(
                          value: s.studentId, child: Text(s.studentName)),
                  ],
                  onChanged: (v) => setLocal(() => studentId = v ?? studentId),
                ),
                DropdownButtonFormField<String>(
                  initialValue: subjectId,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Subject'),
                  items: [
                    for (final s in subjects)
                      DropdownMenuItem(
                          value: s.subjectId, child: Text(s.subjectName)),
                  ],
                  onChanged: (v) => setLocal(() => subjectId = v ?? subjectId),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Enrol')),
          ],
        ),
      ),
    );
    if (ok != true) return;
    final student = students.firstWhere((s) => s.studentId == studentId);
    final subject = subjects.firstWhere((s) => s.subjectId == subjectId);
    await ref.read(cambridgeRepositoryProvider).enroll(
          studentId: studentId,
          studentName: student.studentName,
          subjectId: subjectId,
          subjectName: subject.subjectName,
          classType: 'O/A Level',
          academicYearId: yearId,
        );
    ref.invalidate(cambridgeEnrollmentsProvider);
  }
}
