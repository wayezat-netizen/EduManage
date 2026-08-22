/// Cambridge (O/A Level) pages (audit §B.3): Start Cambridge Exam (create an
/// exam tagged with Cambridge's own exam-type vocabulary) and Add Students (the
/// genuine Student × Subject enrollment mapping). Subjects reuse the shared
/// SubjectCatalogPage; Annual Results reuse the shared AnnualResultsPage.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/widgets/widgets.dart';
import '../../domain/entities/enrichment.dart';
import '../controllers/exam_providers.dart';
import '../controllers/exam_list_controller.dart';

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
    // The school's real Cambridge sections.
    final cambridgeClasses = ref
            .watch(curriculumClassesProvider(CurriculumType.cambridge))
            .valueOrNull ??
        const [];
    return PageScaffold(
      title: 'Start Cambridge Exam',
      subtitle:
          'Create a Cambridge exam (Quiz / Week / Mock / Final Term / Monthly).',
      child: AppCard(
        // The app's own field widgets, matching Add Board Exam and every
        // other form in the portal.
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppDropdownField<String>(
              label: 'Exam Type',
              value: _examType,
              items: [for (final t in _cambridgeExamTypes) (t, t)],
              onChanged: (v) => setState(() => _examType = v ?? _examType),
              required: true,
            ),
            const SizedBox(height: 16),
            AppDropdownField<String>(
              label: 'Class',
              value: _classId,
              items: [for (final c in cambridgeClasses) (c.id, c.name)],
              onChanged: (v) => setState(() => _classId = v),
              required: true,
            ),
            const SizedBox(height: 16),
            AppTextField(
              label: 'Exam Name',
              controller: _name,
              hintText: 'Defaults to the exam type when left blank',
            ),
            const SizedBox(height: 24),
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
    final cls = (ref
                .read(curriculumClassesProvider(CurriculumType.cambridge))
                .valueOrNull ??
            const [])
        .where((c) => c.id == _classId)
        .firstOrNull;
    if (cls == null) {
      AppSnackbar.error(context, 'Pick a class first.');
      return;
    }
    final subjects = await ref
        .read(subjectCatalogRepositoryProvider)
        .fetchSubjects(CurriculumType.cambridge);
    final result = await ref
        .read(examRepositoryProvider)
        .createExam(
          curriculumType: CurriculumType.cambridge,
          classId: cls.id,
          className: cls.name,
          termName: 'Cambridge',
          name: _name.text.trim().isEmpty ? _examType : _name.text.trim(),
          subjects: subjects,
          examType: _examType,
        );
    if (!mounted) return;
    result.match((failure) => AppSnackbar.error(context, failure.message), (_) {
      _name.clear();
      ref.invalidate(examListControllerProvider(CurriculumType.cambridge));
      AppSnackbar.success(context, 'Cambridge exam created.');
    });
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
            AppColumn(
              label: 'Student',
              cell: (e) => NameCell(e.studentName, icon: Icons.person_rounded),
            ),
            AppColumn(label: 'Subject', cell: (e) => TagCell(e.subjectName)),
            AppColumn(label: 'Class Type', cell: (e) => ValueCell(e.classType)),
            AppColumn(
              label: '',
              cell: (e) => RowActions([
                RowAction(
                  icon: Icons.delete_outline_rounded,
                  tooltip: 'Remove enrollment',
                  danger: true,
                  onPressed: () => guardedAction(
                    context,
                    () async {
                      await ref.read(cambridgeRepositoryProvider).unenroll(e.id);
                      ref.invalidate(cambridgeEnrollmentsProvider);
                    },
                    failureMessage: 'Could not remove the enrollment',
                  ),
                ),
              ]),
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

    // The school's real Cambridge students, not the offline roster seed.
    final students = await ref
        .read(curriculumStudentsProvider(CurriculumType.cambridge).future);
    if (students.isEmpty) {
      if (context.mounted) {
        AppSnackbar.warning(
          context,
          'No students are enrolled in a Cambridge class yet.',
        );
      }
      return;
    }

    final yearId = years
        .firstWhere((y) => y.current, orElse: () => years.first)
        .id;

    if (!context.mounted) return;
    await AppFormPage.push(
      context,
      title: 'Enrol Student',
      fields: [
        DropdownSpec(
          'studentId',
          'Student',
          required: true,
          items: [for (final s in students) (s.id, s.name)],
        ),
        DropdownSpec(
          'subjectId',
          'Subject',
          required: true,
          items: [for (final s in subjects) (s.subjectId, s.subjectName)],
        ),
      ],
      initialValues: {
        'studentId': students.first.id,
        'subjectId': subjects.first.subjectId,
      },
      submitLabel: 'Enrol',
      successMessage: 'Student enrolled.',
      onSubmit: (values) async {
        final studentId = values['studentId'] as String;
        final subjectId = values['subjectId'] as String;
        final student = students.firstWhere((s) => s.id == studentId);
        final subject = subjects.firstWhere((s) => s.subjectId == subjectId);
        await ref
            .read(cambridgeRepositoryProvider)
            .enroll(
              studentId: studentId,
              studentName: student.name,
              subjectId: subjectId,
              subjectName: subject.subjectName,
              classType: 'O/A Level',
              academicYearId: yearId,
            );
        ref.invalidate(cambridgeEnrollmentsProvider);
      },
    );
  }
}
