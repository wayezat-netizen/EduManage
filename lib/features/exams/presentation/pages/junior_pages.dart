/// Junior enrichment pages (audit §B.8): Point System (catalog), Add Point,
/// My Performance Duration (per-student point totals), Extra Classes, Syllabus.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../attendance/data/repositories/mock/mock_attendance_data.dart'
    as roster;
import '../../domain/entities/enrichment.dart';
import '../controllers/exam_providers.dart';

List<({String id, String name})> _juniorStudents() {
  final ids = roster.seedClasses
      .where((c) => c.curriculumType == CurriculumType.junior)
      .map((c) => c.id)
      .toSet();
  return [
    for (final entry in roster.seedRosters().entries)
      if (ids.contains(entry.key))
        for (final s in entry.value) (id: s.studentId, name: s.studentName),
  ];
}

class PointSystemPage extends ConsumerWidget {
  const PointSystemPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return PageScaffold(
      title: 'Point System',
      subtitle: 'The merit/behaviour point catalog (separate from marks).',
      child: AppDataTable<({String category, int points})>(
        rows: PointCatalog.entries,
        columns: [
          AppColumn(label: 'Category', cell: (e) => Text(e.category)),
          AppColumn(
            label: 'Points',
            numeric: true,
            cell: (e) => Text(e.points > 0 ? '+${e.points}' : '${e.points}'),
            sortBy: (e) => e.points.toDouble(),
          ),
        ],
      ),
    );
  }
}

class AddPointPage extends ConsumerWidget {
  const AddPointPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final points = ref.watch(meritPointsProvider);
    return PageScaffold(
      title: 'Add Point',
      subtitle: 'Award merit/behaviour points to a junior student.',
      action: FilledButton.icon(
        onPressed: () => _add(context, ref),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Award Point'),
      ),
      child: AsyncView<List<MeritPoint>>(
        value: points,
        refresh: meritPointsProvider,
        emptyIcon: Icons.stars_rounded,
        emptyTitle: 'No points awarded yet',
        builder: (list) => AppDataTable<MeritPoint>(
          rows: list,
          columns: [
            AppColumn(label: 'Student', cell: (p) => Text(p.studentName)),
            AppColumn(label: 'Category', cell: (p) => Text(p.category)),
            AppColumn(
              label: 'Points',
              numeric: true,
              cell: (p) => Text(p.points > 0 ? '+${p.points}' : '${p.points}'),
            ),
            AppColumn(
              label: 'Date',
              cell: (p) => Text('${p.date.day}/${p.date.month}/${p.date.year}'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _add(BuildContext context, WidgetRef ref) async {
    final students = _juniorStudents();
    if (students.isEmpty) return;
    await AppFormDialog.show(
      context,
      title: 'Award Point',
      fields: [
        DropdownSpec(
          'studentId',
          'Student',
          required: true,
          items: [for (final s in students) (s.id, s.name)],
        ),
        DropdownSpec(
          'category',
          'Category',
          required: true,
          items: [
            for (final e in PointCatalog.entries)
              (
                e.category,
                '${e.category} (${e.points > 0 ? '+' : ''}${e.points})',
              ),
          ],
        ),
      ],
      initialValues: {
        'studentId': students.first.id,
        'category': PointCatalog.entries.first.category,
      },
      submitLabel: 'Award',
      successMessage: 'Point awarded.',
      onSubmit: (values) async {
        final studentId = values['studentId'] as String;
        final category = values['category'] as String;
        final student = students.firstWhere((s) => s.id == studentId);
        final entry = PointCatalog.entries.firstWhere(
          (e) => e.category == category,
        );
        await ref
            .read(juniorEnrichmentRepositoryProvider)
            .addPoint(
              studentId: studentId,
              studentName: student.name,
              category: entry.category,
              points: entry.points,
            );
        ref.invalidate(meritPointsProvider);
      },
    );
  }
}

class MyPerformanceDurationPage extends ConsumerWidget {
  const MyPerformanceDurationPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final points = ref.watch(meritPointsProvider);
    return PageScaffold(
      title: 'My Performance Duration',
      subtitle: 'Running merit-point totals per student.',
      child: AsyncView<List<MeritPoint>>(
        value: points,
        refresh: meritPointsProvider,
        emptyIcon: Icons.insights_rounded,
        emptyTitle: 'No points recorded',
        builder: (list) {
          final totals = <String, ({String name, int total})>{};
          for (final p in list) {
            final prev = totals[p.studentId];
            totals[p.studentId] = (
              name: p.studentName,
              total: (prev?.total ?? 0) + p.points,
            );
          }
          final rows = totals.values.toList()
            ..sort((a, b) => b.total.compareTo(a.total));
          return AppDataTable<({String name, int total})>(
            rows: rows,
            columns: [
              AppColumn(label: 'Student', cell: (r) => Text(r.name)),
              AppColumn(
                label: 'Total Points',
                numeric: true,
                cell: (r) => Text('${r.total}'),
                sortBy: (r) => r.total.toDouble(),
              ),
            ],
          );
        },
      ),
    );
  }
}

class ExtraClassesPage extends ConsumerWidget {
  const ExtraClassesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sessions = ref.watch(extraClassesProvider);
    return PageScaffold(
      title: 'Extra Classes',
      subtitle: 'Remedial / tutoring session log.',
      action: FilledButton.icon(
        onPressed: () => _add(context, ref),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Extra Class'),
      ),
      child: AsyncView<List<ExtraClassSession>>(
        value: sessions,
        refresh: extraClassesProvider,
        emptyIcon: Icons.co_present_rounded,
        emptyTitle: 'No extra classes logged',
        builder: (list) => AppDataTable<ExtraClassSession>(
          rows: list,
          columns: [
            AppColumn(label: 'Teacher', cell: (s) => Text(s.teacherName)),
            AppColumn(label: 'Subject', cell: (s) => Text(s.subject)),
            AppColumn(label: 'Class', cell: (s) => Text(s.className)),
            AppColumn(label: 'Topic', cell: (s) => Text(s.topic)),
            AppColumn(
              label: 'Date',
              cell: (s) => Text('${s.date.day}/${s.date.month}/${s.date.year}'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _add(BuildContext context, WidgetRef ref) async {
    final juniorClasses = roster.seedClasses
        .where((c) => c.curriculumType == CurriculumType.junior)
        .toList();
    if (juniorClasses.isEmpty) return;
    await AppFormDialog.show(
      context,
      title: 'Add Extra Class',
      fields: [
        const TextSpec('teacher', 'Teacher'),
        const TextSpec('subject', 'Subject'),
        DropdownSpec(
          'classId',
          'Class',
          required: true,
          items: [for (final c in juniorClasses) (c.id, c.name)],
        ),
        const TextSpec('topic', 'Topic'),
      ],
      initialValues: {
        'teacher': '',
        'subject': '',
        'classId': juniorClasses.first.id,
        'topic': '',
      },
      submitLabel: 'Add',
      successMessage: 'Extra class added.',
      onSubmit: (values) async {
        final classId = values['classId'] as String;
        final cls = juniorClasses.firstWhere((c) => c.id == classId);
        await ref
            .read(juniorEnrichmentRepositoryProvider)
            .addExtraClass(
              teacherName: (values['teacher'] as String).trim(),
              subject: (values['subject'] as String).trim(),
              classId: classId,
              className: cls.name,
              date: DateTime.now(),
              topic: (values['topic'] as String).trim(),
            );
        ref.invalidate(extraClassesProvider);
      },
    );
  }
}

class SyllabusPage extends ConsumerWidget {
  const SyllabusPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final docs = ref.watch(syllabusProvider);
    return PageScaffold(
      title: 'Syllabus',
      subtitle: 'Syllabus entries per class/subject.',
      action: FilledButton.icon(
        onPressed: () => _add(context, ref),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Syllabus'),
      ),
      child: AsyncView<List<SyllabusDocument>>(
        value: docs,
        refresh: syllabusProvider,
        emptyIcon: Icons.menu_book_rounded,
        emptyTitle: 'No syllabus entries',
        builder: (list) => AppDataTable<SyllabusDocument>(
          rows: list,
          columns: [
            AppColumn(label: 'Title', cell: (d) => Text(d.title)),
            AppColumn(label: 'Class', cell: (d) => Text(d.className)),
            AppColumn(
              label: 'Subject',
              cell: (d) => Text(d.subjectName ?? '—'),
            ),
            AppColumn(
              label: 'Uploaded',
              cell: (d) => Text(
                '${d.uploadDate.day}/${d.uploadDate.month}/${d.uploadDate.year}',
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _add(BuildContext context, WidgetRef ref) async {
    final juniorClasses = roster.seedClasses
        .where((c) => c.curriculumType == CurriculumType.junior)
        .toList();
    if (juniorClasses.isEmpty) return;
    await AppFormDialog.show(
      context,
      title: 'Add Syllabus',
      fields: [
        const TextSpec('title', 'Title', required: true),
        DropdownSpec(
          'classId',
          'Class',
          required: true,
          items: [for (final c in juniorClasses) (c.id, c.name)],
        ),
        const TextSpec('subject', 'Subject'),
      ],
      initialValues: {
        'title': '',
        'classId': juniorClasses.first.id,
        'subject': '',
      },
      submitLabel: 'Add',
      successMessage: 'Syllabus added.',
      onSubmit: (values) async {
        final classId = values['classId'] as String;
        final cls = juniorClasses.firstWhere((c) => c.id == classId);
        final subject = (values['subject'] as String).trim();
        await ref
            .read(juniorEnrichmentRepositoryProvider)
            .addSyllabus(
              classId: classId,
              className: cls.name,
              title: (values['title'] as String).trim(),
              subjectName: subject.isEmpty ? null : subject,
            );
        ref.invalidate(syllabusProvider);
      },
    );
  }
}
