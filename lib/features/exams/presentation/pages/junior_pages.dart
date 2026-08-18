/// Junior enrichment pages (audit §B.8): Point System (catalog), Add Point,
/// My Performance Duration (per-student point totals), Extra Classes, Syllabus.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../../../core/config/school_identity.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../attendance/data/repositories/mock/mock_attendance_data.dart'
    as roster;
import '../../../../features/teachers/data/repositories/mock/mock_staff_data.dart'
    as staff_data;
import '../../data/repositories/mock/mock_exam_data.dart' show seedSubjects;
import '../../domain/entities/enrichment.dart';
import '../controllers/exam_providers.dart';

String _curriculumLabel(String curriculum) => switch (curriculum) {
  CurriculumType.junior => 'Junior',
  CurriculumType.middle => 'Middle',
  CurriculumType.board => 'Board',
  CurriculumType.cambridge => 'Cambridge',
  _ => curriculum,
};

bool _classHasCurriculum(String classId, String curriculum) => roster
    .seedClasses
    .any((c) => c.id == classId && c.curriculumType == curriculum);

/// Student ids belonging to a curriculum, built once per curriculum instead of
/// once per table row.
///
/// This replaces a `_studentHasCurriculum(studentId, curriculum)` predicate
/// that was called from inside `list.where(...)`: for every row it re-scanned
/// every class in the curriculum and, for each, rebuilt the entire roster map.
/// A 50-row points table cost ~200 full roster rebuilds per frame. Now it is
/// one `Set` build per curriculum and an O(1) `contains` per row.
final Map<String, Set<String>> _curriculumStudentIds = {};

Set<String> _studentIdsFor(String curriculum) =>
    _curriculumStudentIds.putIfAbsent(curriculum, () {
      final rosters = roster.seedRosters();
      return {
        for (final c in roster.seedClasses)
          if (c.curriculumType == curriculum)
            for (final s in rosters[c.id] ?? const []) s.studentId,
      };
    });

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
          rows: list
              .where(
                (p) => _studentIdsFor(curriculumType).contains(p.studentId),
              )
              .toList(),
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
          final ids = _studentIdsFor(curriculumType);
          for (final p in list.where((p) => ids.contains(p.studentId))) {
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
              .where((s) => _classHasCurriculum(s.classId, curriculumType))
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
              .where((d) => _classHasCurriculum(d.classId, curriculumType))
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
                  onPressed: () => _downloadSyllabusPdf(context, d),
                ),
              ]),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _downloadSyllabusPdf(
    BuildContext context,
    SyllabusDocument doc,
  ) async {
    final pdf = pw.Document();

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (pw.Context ctx) {
          return pw.Padding(
            padding: const pw.EdgeInsets.all(32),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Header(
                  level: 0,
                  child: pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Text(
                        SchoolIdentity.name,
                        style: pw.TextStyle(
                          fontSize: 24,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                      pw.Text(
                        'Syllabus Document',
                        style: const pw.TextStyle(
                          fontSize: 12,
                          color: PdfColors.grey700,
                        ),
                      ),
                    ],
                  ),
                ),
                pw.SizedBox(height: 20),
                pw.Text(
                  'Title: ${doc.title}',
                  style: pw.TextStyle(
                    fontSize: 18,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.SizedBox(height: 10),
                pw.Divider(),
                pw.SizedBox(height: 10),
                pw.Text(
                  'Class: ${doc.className}',
                  style: const pw.TextStyle(fontSize: 14),
                ),
                pw.Text(
                  'Subject: ${doc.subjectName ?? 'General'}',
                  style: const pw.TextStyle(fontSize: 14),
                ),
                pw.Text(
                  'Uploaded Date: ${doc.uploadDate.day}/${doc.uploadDate.month}/${doc.uploadDate.year}',
                  style: const pw.TextStyle(fontSize: 14),
                ),
                pw.SizedBox(height: 30),
                pw.Text(
                  'Course Outline & Details:',
                  style: pw.TextStyle(
                    fontSize: 16,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.SizedBox(height: 10),
                pw.Text(
                  doc.description ??
                      'This syllabus contains the official curriculum and topic breakdown for the semester. '
                          'Students are expected to review this outline and prepare accordingly for assessments. '
                          'Reference books and materials should be obtained as suggested by the subject teacher.',
                  style: const pw.TextStyle(fontSize: 12),
                ),
                pw.SizedBox(height: 40),
                pw.Align(
                  alignment: pw.Alignment.centerRight,
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.center,
                    children: [
                      pw.Container(
                        width: 120,
                        height: 1,
                        color: PdfColors.black,
                      ),
                      pw.SizedBox(height: 4),
                      pw.Text(
                        'Authorized Signature',
                        style: const pw.TextStyle(fontSize: 10),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );

    final bytes = await pdf.save();
    await Printing.sharePdf(
      bytes: bytes,
      filename: 'syllabus_${doc.className}_${doc.subjectName ?? doc.title}.pdf',
    );
  }

  Future<void> _add(BuildContext context, WidgetRef ref) async {
    final juniorClasses = roster.seedClasses
        .where((c) => c.curriculumType == curriculumType)
        .toList();
    if (juniorClasses.isEmpty) return;
    await AppFormPage.push(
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
    final juniorClasses = roster.seedClasses
        .where((c) => c.curriculumType == widget.curriculumType)
        .toList();

    if (_selectedClassId == null && juniorClasses.isNotEmpty) {
      _selectedClassId = juniorClasses.first.id;
    }

    final students = <({String id, String name})>[];
    if (_selectedClassId != null) {
      final classRoster = roster.seedRosters()[_selectedClassId];
      if (classRoster != null) {
        for (final s in classRoster) {
          students.add((id: s.studentId, name: s.studentName));
        }
      }
    }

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
          breadcrumbs: [_curriculumLabel(widget.curriculumType), 'Add Point'],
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
    final juniorClasses = roster.seedClasses
        .where((c) => c.curriculumType == widget.curriculumType)
        .toList();

    if (_selectedClassId == null && juniorClasses.isNotEmpty) {
      _selectedClassId = juniorClasses.first.id;
    }

    final students = <String>['All Students'];
    if (_selectedClassId != null) {
      final classRoster = roster.seedRosters()[_selectedClassId];
      if (classRoster != null) {
        for (final s in classRoster) {
          students.add(s.studentName);
        }
      }
    }

    if (_selectedStudentName == null ||
        !students.contains(_selectedStudentName)) {
      _selectedStudentName = students.first;
    }

    // Use the school staff directory as the source of truth. Coordinators with
    // a teaching assignment are included too, while staff who have left are not.
    final teachers = staff_data
        .seedStaff()
        .where(
          (s) => s.status.toLowerCase() == 'active' && s.teacherSubject != null,
        )
        .map((s) => s.fullName)
        .toList();

    final subjects = seedSubjects(
      widget.curriculumType,
    ).map((subject) => subject.subjectName).toSet().toList()..sort();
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
          breadcrumbs: [
            _curriculumLabel(widget.curriculumType),
            'Extra Classes',
          ],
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

    final curriculumClasses = roster.seedClasses
        .where((c) => c.curriculumType == widget.curriculumType)
        .toList();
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
