/// Junior enrichment pages (audit §B.8): Point System (catalog), Add Point,
/// My Performance Duration (per-student point totals), Extra Classes, Syllabus.
library;

import 'dart:typed_data';

import 'package:file_picker/file_picker.dart' show FileType;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:printing/printing.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../cmr/presentation/controllers/cmr_providers.dart'
    show cmrClassRosterProvider;
import '../../../teachers/presentation/controllers/staff_list_controller.dart';
import '../../domain/entities/enrichment.dart';
import '../controllers/exam_providers.dart';

String _curriculumLabel(String curriculum) => switch (curriculum) {
  CurriculumType.junior => 'Junior',
  CurriculumType.middle => 'Middle',
  CurriculumType.board => 'Board',
  CurriculumType.cambridge => 'Cambridge',
  _ => curriculum,
};

/// Whether [classId] is one of the school's classes on this curriculum track.
///
/// Reads the live section catalogue. It used to scan the offline `seedClasses`
/// constant, so an extra class or syllabus entry filed against a real section
/// was filtered straight out of the table that was meant to show it.
bool _classHasCurriculum(WidgetRef ref, String classId, String curriculum) {
  final classes = ref.watch(curriculumClassesProvider(curriculum)).valueOrNull;
  if (classes == null) return false;
  return classes.any((c) => c.id == classId);
}

/// Student ids on a curriculum track — an O(1) membership test per table row,
/// resolved once by [curriculumStudentIdsProvider] rather than rebuilding the
/// whole roster inside `list.where(...)`.
Set<String> _studentIdsFor(WidgetRef ref, String curriculum) =>
    ref.watch(curriculumStudentIdsProvider(curriculum)).valueOrNull ??
    const <String>{};

class PointSystemPage extends ConsumerWidget {
  const PointSystemPage({
    super.key,
    this.curriculumType = CurriculumType.junior,
  });

  final String curriculumType;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return PageScaffold(
      title: 'Point System',
      subtitle:
          'The merit/behaviour point catalog for ${_curriculumLabel(curriculumType)} (separate from marks).',
      child: Builder(
        builder: (context) {
          final t = Theme.of(context).extension<AppTokens>()!;
          return AppDataTable<({String category, int points})>(
            rows: PointCatalog.entries,
            columns: [
              AppColumn(
                label: 'Category',
                cell: (e) => NameCell(e.category, icon: Icons.stars_rounded),
              ),
              AppColumn(
                label: 'Points',
                numeric: true,
                // A merit catalog is half rewards and half penalties, and the
                // sign was the only thing distinguishing them. Green/red pills
                // make that split readable at a glance.
                cell: (e) => TagCell(
                  e.points > 0 ? '+${e.points}' : '${e.points}',
                  tone: e.points > 0 ? t.green : t.red,
                ),
                sortBy: (e) => e.points.toDouble(),
              ),
            ],
          );
        },
      ),
    );
  }
}

class AddPointPage extends ConsumerWidget {
  const AddPointPage({super.key, this.curriculumType = CurriculumType.junior});

  final String curriculumType;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final points = ref.watch(meritPointsProvider);
    return PageScaffold(
      title: 'Add Point',
      subtitle:
          'Award merit/behaviour points to a ${_curriculumLabel(curriculumType)} student.',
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
          rows: () {
            final ids = _studentIdsFor(ref, curriculumType);
            // A roster can briefly be unavailable while its remote query is
            // loading. Hiding every saved point in that state made a
            // successful award look as though it had disappeared.
            return list
                .where((p) => ids.isEmpty || ids.contains(p.studentId))
                .toList();
          }(),
          columns: [
            AppColumn(
              label: 'Student',
              cell: (p) => NameCell(p.studentName, icon: Icons.person_rounded),
            ),
            AppColumn(label: 'Category', cell: (p) => ValueCell(p.category)),
            AppColumn(
              label: 'Points',
              numeric: true,
              cell: (p) => TagCell(
                p.points > 0 ? '+${p.points}' : '${p.points}',
                tone: p.points > 0 ? t.green : t.red,
              ),
            ),
            AppColumn(label: 'Date', cell: (p) => DateCell(p.date)),
          ],
        ),
      ),
    );
  }

  Future<void> _add(BuildContext context, WidgetRef ref) async {
    final success = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => AwardPointFormPage(curriculumType: curriculumType),
      ),
    );
    if (!context.mounted) return;
    if (success == true) {
      ref.invalidate(meritPointsProvider);
      AppSnackbar.success(context, 'Point awarded.');
    }
  }
}

class MyPerformanceDurationPage extends ConsumerWidget {
  const MyPerformanceDurationPage({
    super.key,
    this.curriculumType = CurriculumType.junior,
  });

  final String curriculumType;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final points = ref.watch(meritPointsProvider);
    return PageScaffold(
      title: 'My Performance Duration',
      subtitle:
          'Running merit-point totals for ${_curriculumLabel(curriculumType)} students.',
      child: AsyncView<List<MeritPoint>>(
        value: points,
        refresh: meritPointsProvider,
        emptyIcon: Icons.insights_rounded,
        emptyTitle: 'No points recorded',
        builder: (list) {
          final totals = <String, ({String name, int total})>{};
          final ids = _studentIdsFor(ref, curriculumType);
          for (final p
              in list.where((p) => ids.isEmpty || ids.contains(p.studentId))) {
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
              AppColumn(
                label: 'Student',
                cell: (r) => NameCell(r.name, icon: Icons.person_rounded),
              ),
              AppColumn(
                label: 'Total Points',
                numeric: true,
                cell: (r) => TagCell(
                  r.total > 0 ? '+${r.total}' : '${r.total}',
                  tone: r.total >= 0 ? t.green : t.red,
                ),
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
  const ExtraClassesPage({
    super.key,
    this.curriculumType = CurriculumType.junior,
  });

  final String curriculumType;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sessions = ref.watch(extraClassesProvider);
    return PageScaffold(
      title: 'Extra Classes',
      subtitle:
          'Remedial / tutoring sessions for ${_curriculumLabel(curriculumType)}.',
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
          rows: list
              .where((s) => _classHasCurriculum(ref, s.classId, curriculumType))
              .toList(),
          columns: [
            AppColumn(
              label: 'Teacher',
              cell: (s) => NameCell(
                s.teacherName,
                subtitle: s.subject,
                icon: Icons.co_present_rounded,
              ),
            ),
            AppColumn(label: 'Class', cell: (s) => TagCell(s.className)),
            AppColumn(
              label: 'Student',
              cell: (s) => ValueCell(s.studentName ?? 'All Students'),
            ),
            AppColumn(
              label: 'Extra Hours',
              numeric: true,
              cell: (s) => ValueCell(
                s.extraHours != null ? '${s.extraHours} hrs' : null,
              ),
              sortBy: (s) => s.extraHours ?? 0.0,
            ),
            AppColumn(
              label: 'Topic',
              cell: (s) => ValueCell(s.topic, maxWidth: 240),
            ),
            AppColumn(label: 'Date', cell: (s) => DateCell(s.date)),
          ],
        ),
      ),
    );
  }

  Future<void> _add(BuildContext context, WidgetRef ref) async {
    final success = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => AddExtraClassFormPage(curriculumType: curriculumType),
      ),
    );
    if (!context.mounted) return;
    if (success == true) {
      ref.invalidate(extraClassesProvider);
      AppSnackbar.success(context, 'Extra class added.');
    }
  }
}

class SyllabusPage extends ConsumerWidget {
  const SyllabusPage({super.key, this.curriculumType = CurriculumType.junior});

  final String curriculumType;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final docs = ref.watch(syllabusProvider);
    return PageScaffold(
      title: 'Syllabus',
      subtitle:
          'Downloadable syllabus entries for ${_curriculumLabel(curriculumType)} classes.',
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
          rows: list
              .where((d) => _classHasCurriculum(ref, d.classId, curriculumType))
              .toList(),
          columns: [
            AppColumn(
              label: 'Title',
              cell: (d) => NameCell(
                d.title,
                subtitle: d.subjectName,
                icon: Icons.menu_book_rounded,
              ),
            ),
            AppColumn(label: 'Class', cell: (d) => TagCell(d.className)),
            AppColumn(label: 'Uploaded', cell: (d) => DateCell(d.uploadDate)),
            AppColumn(
              label: '',
              cell: (d) => RowActions([
                RowAction(
                  icon: Icons.download_rounded,
                  tooltip: 'Download PDF',
                  onPressed: () => _downloadSyllabusPdf(context, ref, d),
                ),
              ]),
            ),
          ],
        ),
      ),
    );
  }

  /// Opens the uploaded PDF. The bytes come from wherever the repository put
  /// them (Supabase Storage live, memory offline), so the sheet the guardian
  /// gets is the file that was uploaded — not a generated stand-in.
  Future<void> _downloadSyllabusPdf(
    BuildContext context,
    WidgetRef ref,
    SyllabusDocument doc,
  ) async {
    try {
      final bytes = await ref
          .read(juniorEnrichmentRepositoryProvider)
          .readSyllabus(doc);
      await Printing.sharePdf(
        bytes: bytes,
        filename: doc.fileName ?? '${doc.className}_syllabus.pdf',
      );
    } catch (e) {
      if (context.mounted) {
        AppSnackbar.error(context, 'Could not open the syllabus. $e');
      }
    }
  }

  /// A syllabus entry IS its PDF: pick a class, pick the file, upload. No
  /// title or subject is asked for — the file's own name titles the entry.
  Future<void> _add(BuildContext context, WidgetRef ref) async {
    // The school's real sections on this track, so a syllabus is filed against
    // a class that exists and the Syllabus table can find it again.
    final classes =
        await ref.read(curriculumClassesProvider(curriculumType).future);
    if (classes.isEmpty) {
      if (context.mounted) {
        AppSnackbar.warning(
          context,
          'No ${_curriculumLabel(curriculumType)} classes yet — add one first.',
        );
      }
      return;
    }
    if (!context.mounted) return;
    await AppFormPage.push(
      context,
      title: 'Add Syllabus',
      subtitle: 'Upload the syllabus PDF for a class.',
      fields: [
        DropdownSpec(
          'classId',
          'Class',
          required: true,
          items: [for (final c in classes) (c.id, c.name)],
        ),
        const FileSpec(
          'file',
          'Syllabus PDF',
          required: true,
          type: FileType.custom,
          allowedExtensions: ['pdf'],
          emptyText: 'No PDF selected',
        ),
      ],
      initialValues: {'classId': classes.first.id},
      submitLabel: 'Upload',
      successMessage: 'Syllabus uploaded.',
      onSubmit: (values) async {
        final name = (values['file'] as String? ?? '').trim();
        final bytes = values['fileBytes'] as Uint8List?;
        if (name.isEmpty || bytes == null || bytes.isEmpty) {
          throw StateError('Choose a PDF file to upload.');
        }
        final classId = values['classId'] as String;
        final cls = classes.firstWhere((c) => c.id == classId);
        await ref
            .read(juniorEnrichmentRepositoryProvider)
            .addSyllabus(
              classId: classId,
              className: cls.name,
              fileName: name,
              fileBytes: bytes,
            );
        ref.invalidate(syllabusProvider);
      },
    );
  }
}

class AwardPointFormPage extends ConsumerStatefulWidget {
  const AwardPointFormPage({super.key, required this.curriculumType});

  final String curriculumType;

  @override
  ConsumerState<AwardPointFormPage> createState() => _AwardPointFormPageState();
}

class _AwardPointFormPageState extends ConsumerState<AwardPointFormPage> {
  final _formKey = GlobalKey<FormState>();
  DateTime _selectedDate = DateTime.now();
  String? _selectedClassId;
  String? _selectedStudentId;
  String? _selectedStudentName;
  String? _selectedCategory;
  int _selectedPoints = 0;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    // Live sections and their live rosters — the pickers used to offer the
    // offline seed's classes and pupils, so a point could be awarded to a
    // student who is not enrolled and would then never show in any table.
    final juniorClasses = ref.watch(enrolledClassesProvider).valueOrNull ??
        const [];

    if (_selectedClassId == null && juniorClasses.isNotEmpty) {
      _selectedClassId = juniorClasses.first.id;
    }

    final students = <({String id, String name})>[
      if (_selectedClassId != null)
        for (final s in ref
                .watch(cmrClassRosterProvider(_selectedClassId!))
                .valueOrNull ??
            const [])
          (id: s.id, name: s.name),
    ];

    if (_selectedStudentId == null ||
        !students.any((s) => s.id == _selectedStudentId)) {
      if (students.isNotEmpty) {
        _selectedStudentId = students.first.id;
        _selectedStudentName = students.first.name;
      } else {
        _selectedStudentId = null;
        _selectedStudentName = null;
      }
    }

    if (_selectedCategory == null && PointCatalog.entries.isNotEmpty) {
      _selectedCategory = PointCatalog.entries.first.category;
      _selectedPoints = PointCatalog.entries.first.points;
    }

    // The shared form chrome — masthead, breadcrumb trail and a Cancel/submit
    // action row — instead of an AppBar and a hand-styled blue card heading
    // that no other form in the portal has.
    return Scaffold(
      backgroundColor: t.bg,
      body: SafeArea(
        child: PageScaffold(
          title: 'Award Point',
          subtitle:
              'Award a merit or behaviour point to a '
              '${_curriculumLabel(widget.curriculumType)} student.',
          icon: Icons.stars_rounded,
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      AppDateField(
                        label: 'Select Date',
                        value: _selectedDate,
                        onChanged: (date) {
                          setState(() {
                            _selectedDate = date;
                          });
                        },
                        required: true,
                      ),
                      const SizedBox(height: 16),
                      AppDropdownField<String>(
                        label: 'Select Class',
                        value: _selectedClassId,
                        items: [for (final c in juniorClasses) (c.id, c.name)],
                        onChanged: (val) {
                          setState(() {
                            _selectedClassId = val;
                            _selectedStudentId = null;
                          });
                        },
                        required: true,
                      ),
                      const SizedBox(height: 16),
                      AppDropdownField<String>(
                        label: 'Select Student',
                        value: _selectedStudentId,
                        items: [for (final s in students) (s.id, s.name)],
                        onChanged: (val) {
                          setState(() {
                            _selectedStudentId = val;
                            if (val != null) {
                              _selectedStudentName = students
                                  .firstWhere((s) => s.id == val)
                                  .name;
                            }
                          });
                        },
                        required: true,
                      ),
                      const SizedBox(height: 16),
                      AppDropdownField<String>(
                        label: 'Select Point',
                        value: _selectedCategory,
                        items: [
                          for (final e in PointCatalog.entries)
                            (
                              e.category,
                              '${e.category} (${e.points > 0 ? '+' : ''}${e.points})',
                            ),
                        ],
                        onChanged: (val) {
                          setState(() {
                            _selectedCategory = val;
                            if (val != null) {
                              _selectedPoints = PointCatalog.entries
                                  .firstWhere((e) => e.category == val)
                                  .points;
                            }
                          });
                        },
                        required: true,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    AppButton(
                      label: 'Cancel',
                      variant: AppButtonVariant.text,
                      onPressed: () => Navigator.of(context).pop(false),
                    ),
                    const SizedBox(width: 12),
                    AppButton(label: 'Add Point Mark', onPressed: _submit),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate() ||
        _selectedStudentId == null ||
        _selectedStudentName == null ||
        _selectedCategory == null) {
      return;
    }

    try {
      await ref
          .read(juniorEnrichmentRepositoryProvider)
          .addPoint(
            studentId: _selectedStudentId!,
            studentName: _selectedStudentName!,
            category: _selectedCategory!,
            points: _selectedPoints,
            date: _selectedDate,
          );
      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      if (mounted) {
        AppSnackbar.error(context, 'Failed to award point: $e');
      }
    }
  }
}

class AddExtraClassFormPage extends ConsumerStatefulWidget {
  const AddExtraClassFormPage({super.key, required this.curriculumType});

  final String curriculumType;

  @override
  ConsumerState<AddExtraClassFormPage> createState() =>
      _AddExtraClassFormPageState();
}

class _AddExtraClassFormPageState extends ConsumerState<AddExtraClassFormPage> {
  final _formKey = GlobalKey<FormState>();
  String? _selectedTeacher;
  String? _selectedClassId;
  String? _selectedStudentName;
  String? _subject;
  DateTime _selectedDate = DateTime.now();
  final _topicController = TextEditingController();
  final _hoursController = TextEditingController();

  @override
  void dispose() {
    _topicController.dispose();
    _hoursController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    // Live sections + their live rosters, not the offline seed.
    final juniorClasses = ref.watch(enrolledClassesProvider).valueOrNull ??
        const [];

    if (_selectedClassId == null && juniorClasses.isNotEmpty) {
      _selectedClassId = juniorClasses.first.id;
    }

    final students = <String>[
      'All Students',
      if (_selectedClassId != null)
        for (final s in ref
                .watch(cmrClassRosterProvider(_selectedClassId!))
                .valueOrNull ??
            const [])
          s.name,
    ];

    if (_selectedStudentName == null ||
        !students.contains(_selectedStudentName)) {
      _selectedStudentName = students.first;
    }

    // The school staff directory is the source of truth. Coordinators with a
    // teaching assignment are included too, while staff who have left are not.
    // This read the `seedStaff()` seed, so the dropdown named teachers the
    // school does not employ.
    final teachers = [
      for (final s in ref.watch(staffListControllerProvider).valueOrNull ??
          const [])
        if (s.isActive)
          s.fullName,
    ];

    // The curriculum's own subject catalogue — the one an admin edits on
    // Academics → Subjects — rather than the hardcoded `seedSubjects()` list,
    // which offered subjects the school does not teach.
    final subjects =
        (ref
                    .watch(subjectCatalogProvider(widget.curriculumType))
                    .valueOrNull ??
                const [])
            .map((subject) => subject.subjectName)
            .toSet()
            .toList()
          ..sort();
    if (_subject == null && subjects.isNotEmpty) {
      _subject = subjects.first;
    }

    if (_selectedTeacher == null && teachers.isNotEmpty) {
      _selectedTeacher = teachers.first;
    }

    // Same shared form chrome as Award Point.
    return Scaffold(
      backgroundColor: t.bg,
      body: SafeArea(
        child: PageScaffold(
          title: 'Add Extra Class',
          subtitle:
              'Log a remedial or tutoring session for a '
              '${_curriculumLabel(widget.curriculumType)} class.',
          icon: Icons.co_present_rounded,
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      AppDropdownField<String>(
                        label: 'Select Teacher',
                        value: _selectedTeacher,
                        items: [for (final name in teachers) (name, name)],
                        onChanged: (val) {
                          setState(() {
                            _selectedTeacher = val;
                          });
                        },
                        required: true,
                      ),
                      const SizedBox(height: 16),
                      AppDropdownField<String>(
                        label: 'Select Class',
                        value: _selectedClassId,
                        items: [for (final c in juniorClasses) (c.id, c.name)],
                        onChanged: (val) {
                          setState(() {
                            _selectedClassId = val;
                            _selectedStudentName = null;
                          });
                        },
                        required: true,
                      ),
                      const SizedBox(height: 16),
                      AppDropdownField<String>(
                        label: 'Select Student',
                        value: _selectedStudentName,
                        items: [for (final name in students) (name, name)],
                        onChanged: (val) {
                          setState(() {
                            _selectedStudentName = val;
                          });
                        },
                        required: true,
                      ),
                      const SizedBox(height: 16),
                      AppDropdownField<String>(
                        label: 'Select Subject',
                        value: _subject,
                        items: [
                          for (final subject in subjects) (subject, subject),
                        ],
                        onChanged: (val) => setState(() => _subject = val),
                        required: true,
                      ),
                      const SizedBox(height: 16),
                      AppDateField(
                        label: 'Select Date',
                        value: _selectedDate,
                        onChanged: (date) {
                          setState(() {
                            _selectedDate = date;
                          });
                        },
                        required: true,
                      ),
                      const SizedBox(height: 16),
                      AppTextField(
                        label: 'Topic',
                        controller: _topicController,
                        required: true,
                        maxLines: 2,
                      ),
                      const SizedBox(height: 16),
                      AppTextField(
                        label: 'Extra Hours',
                        controller: _hoursController,
                        required: true,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    AppButton(
                      label: 'Cancel',
                      variant: AppButtonVariant.text,
                      onPressed: () => Navigator.of(context).pop(false),
                    ),
                    const SizedBox(width: 12),
                    AppButton(label: 'Save Extra Hours', onPressed: _submit),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate() ||
        _selectedTeacher == null ||
        _selectedClassId == null ||
        _subject == null ||
        _topicController.text.trim().isEmpty ||
        _hoursController.text.trim().isEmpty) {
      return;
    }

    final curriculumClasses =
        ref.read(enrolledClassesProvider).valueOrNull ?? const [];
    // The State outlives a curriculum switch (the same page type serves all
    // four), so a class picked under the previous curriculum can no longer be
    // in this list.
    final cls = curriculumClasses
        .where((c) => c.id == _selectedClassId)
        .firstOrNull;
    if (cls == null) {
      AppSnackbar.error(context, 'Pick a class for this curriculum.');
      return;
    }
    final hours = double.tryParse(_hoursController.text.trim());
    if (hours == null || hours <= 0) {
      AppSnackbar.error(context, 'Enter a valid number of extra hours.');
      return;
    }

    try {
      await ref
          .read(juniorEnrichmentRepositoryProvider)
          .addExtraClass(
            teacherName: _selectedTeacher!,
            subject: _subject!.trim(),
            classId: _selectedClassId!,
            className: cls.name,
            date: _selectedDate,
            topic: _topicController.text.trim(),
            studentName: _selectedStudentName == 'All Students'
                ? null
                : _selectedStudentName,
            extraHours: hours,
          );
      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      if (mounted) {
        AppSnackbar.error(context, 'Failed to add extra class: $e');
      }
    }
  }
}
