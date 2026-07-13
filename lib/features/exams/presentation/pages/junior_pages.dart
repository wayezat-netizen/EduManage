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
    String studentId = students.first.id;
    var entry = PointCatalog.entries.first;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: const Text('Award Point'),
          content: SizedBox(
            width: 340,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: studentId,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Student'),
                  items: [
                    for (final s in students)
                      DropdownMenuItem(value: s.id, child: Text(s.name)),
                  ],
                  onChanged: (v) => setLocal(() => studentId = v ?? studentId),
                ),
                DropdownButtonFormField<String>(
                  initialValue: entry.category,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Category'),
                  items: [
                    for (final e in PointCatalog.entries)
                      DropdownMenuItem(
                        value: e.category,
                        child: Text('${e.category} (${e.points > 0 ? '+' : ''}${e.points})'),
                      ),
                  ],
                  onChanged: (v) => setLocal(() => entry =
                      PointCatalog.entries.firstWhere((e) => e.category == v)),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Award')),
          ],
        ),
      ),
    );
    if (ok != true) return;
    final student = students.firstWhere((s) => s.id == studentId);
    await ref.read(juniorEnrichmentRepositoryProvider).addPoint(
          studentId: studentId,
          studentName: student.name,
          category: entry.category,
          points: entry.points,
        );
    ref.invalidate(meritPointsProvider);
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
            totals[p.studentId] =
                (name: p.studentName, total: (prev?.total ?? 0) + p.points);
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
    final teacher = TextEditingController();
    final subject = TextEditingController();
    final topic = TextEditingController();
    final juniorClasses = roster.seedClasses
        .where((c) => c.curriculumType == CurriculumType.junior)
        .toList();
    if (juniorClasses.isEmpty) return;
    String classId = juniorClasses.first.id;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: const Text('Add Extra Class'),
          content: SizedBox(
            width: 340,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: teacher, decoration: const InputDecoration(labelText: 'Teacher')),
                TextField(controller: subject, decoration: const InputDecoration(labelText: 'Subject')),
                DropdownButtonFormField<String>(
                  initialValue: classId,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Class'),
                  items: [
                    for (final c in juniorClasses)
                      DropdownMenuItem(value: c.id, child: Text(c.name)),
                  ],
                  onChanged: (v) => setLocal(() => classId = v ?? classId),
                ),
                TextField(controller: topic, decoration: const InputDecoration(labelText: 'Topic')),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Add')),
          ],
        ),
      ),
    );
    if (ok != true) return;
    final cls = juniorClasses.firstWhere((c) => c.id == classId);
    await ref.read(juniorEnrichmentRepositoryProvider).addExtraClass(
          teacherName: teacher.text.trim(),
          subject: subject.text.trim(),
          classId: classId,
          className: cls.name,
          date: DateTime.now(),
          topic: topic.text.trim(),
        );
    ref.invalidate(extraClassesProvider);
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
            AppColumn(label: 'Subject', cell: (d) => Text(d.subjectName ?? '—')),
            AppColumn(
              label: 'Uploaded',
              cell: (d) => Text('${d.uploadDate.day}/${d.uploadDate.month}/${d.uploadDate.year}'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _add(BuildContext context, WidgetRef ref) async {
    final title = TextEditingController();
    final subject = TextEditingController();
    final juniorClasses = roster.seedClasses
        .where((c) => c.curriculumType == CurriculumType.junior)
        .toList();
    if (juniorClasses.isEmpty) return;
    String classId = juniorClasses.first.id;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: const Text('Add Syllabus'),
          content: SizedBox(
            width: 340,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: title, decoration: const InputDecoration(labelText: 'Title')),
                DropdownButtonFormField<String>(
                  initialValue: classId,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Class'),
                  items: [
                    for (final c in juniorClasses)
                      DropdownMenuItem(value: c.id, child: Text(c.name)),
                  ],
                  onChanged: (v) => setLocal(() => classId = v ?? classId),
                ),
                TextField(controller: subject, decoration: const InputDecoration(labelText: 'Subject')),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Add')),
          ],
        ),
      ),
    );
    if (ok != true || title.text.trim().isEmpty) return;
    final cls = juniorClasses.firstWhere((c) => c.id == classId);
    await ref.read(juniorEnrichmentRepositoryProvider).addSyllabus(
          classId: classId,
          className: cls.name,
          title: title.text.trim(),
          subjectName: subject.text.trim().isEmpty ? null : subject.text.trim(),
        );
    ref.invalidate(syllabusProvider);
  }
}
