/// Shared curriculum-parameterised exam pages:
///  • [SubjectCatalogPage] — list + add subjects for a curriculum (serves
///    Board's "Board Subjects"/"Add Board Subject" and Cambridge's "Subjects"/
///    "Add Subjects"), one implementation.
///  • [AnnualResultsPage] — a student's aggregate result across all of a
///    curriculum's exams (serves every curriculum's "Annual Result(s)" leaf).
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/widgets.dart';
import '../../../attendance/data/repositories/mock/mock_attendance_data.dart'
    as roster;
import '../../domain/entities/exam.dart';
import '../../domain/entities/exam_result.dart';
import '../controllers/exam_providers.dart';
import '../exam_format.dart';
import '../widgets/exam_cells.dart';

class SubjectCatalogPage extends ConsumerWidget {
  const SubjectCatalogPage({super.key, required this.curriculumType});

  final String curriculumType;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final subjects = ref.watch(subjectCatalogProvider(curriculumType));
    return PageScaffold(
      title: '${curriculumLabel(curriculumType)} Subjects',
      subtitle: 'The graded subjects for this curriculum.',
      action: FilledButton.icon(
        onPressed: () => _add(context, ref),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Subject'),
      ),
      child: AsyncView<List<ExamSubject>>(
        value: subjects,
        refresh: subjectCatalogProvider(curriculumType),
        emptyIcon: Icons.menu_book_rounded,
        emptyTitle: 'No subjects',
        builder: (list) => AppDataTable<ExamSubject>(
          rows: list,
          columns: [
            AppColumn(
              label: 'Subject',
              cell: (s) =>
                  NameCell(s.subjectName, icon: Icons.menu_book_rounded),
            ),
            AppColumn(
              label: 'Max Marks',
              numeric: true,
              // formatMarks already renders maxima with no decimals, so the
              // shared count cell shows the same figure in the same tabular
              // weight as every other numeric column in the app.
              cell: (s) => CountCell(s.maxMarks.round()),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _add(BuildContext context, WidgetRef ref) async {
    await AppFormPage.push(
      context,
      title: 'Add Subject',
      fields: const [
        TextSpec('name', 'Subject Name', required: true),
        TextSpec('maxMarks', 'Max Marks', keyboardType: TextInputType.number),
      ],
      initialValues: const {'name': '', 'maxMarks': '100'},
      submitLabel: 'Add',
      successMessage: 'Subject added.',
      onSubmit: (values) async {
        await ref
            .read(subjectCatalogRepositoryProvider)
            .addSubject(
              curriculumType: curriculumType,
              name: (values['name'] as String).trim(),
              maxMarks:
                  double.tryParse(values['maxMarks'] as String? ?? '') ?? 100,
            );
        ref.invalidate(subjectCatalogProvider(curriculumType));
      },
    );
  }
}

/// Cached per curriculum: this runs on every rebuild of the Annual Results
/// page — including each keystroke-free `setState` from the year dropdown and
/// the tab strip — and the roster it reads never changes while the page is up.
final Map<String, List<({String id, String name})>> _curriculumStudentsCache =
    {};

List<({String id, String name})> _curriculumStudents(String curriculum) =>
    _curriculumStudentsCache.putIfAbsent(curriculum, () {
      final ids = roster.seedClasses
          .where((c) => c.curriculumType == curriculum)
          .map((c) => c.id)
          .toSet();
      final rosters = roster.seedRosters();
      return [
        for (final entry in rosters.entries)
          if (ids.contains(entry.key))
            for (final s in entry.value) (id: s.studentId, name: s.studentName),
      ];
    });

class _AnnualRow {
  const _AnnualRow({
    required this.studentName,
    required this.examCount,
    required this.averagePercent,
  });
  final String studentName;
  final int examCount;
  final double averagePercent;
}

class ClassResultSummary {
  const ClassResultSummary({
    required this.classId,
    required this.className,
    required this.studentCount,
    required this.averagePercent,
  });
  final String classId;
  final String className;
  final int studentCount;
  final double averagePercent;
}

class StudentExamResultDetail {
  const StudentExamResultDetail({
    required this.examId,
    required this.examName,
    required this.termName,
    this.obtainedMarks,
    required this.totalMaxMarks,
    required this.percentage,
    required this.subjectScores,
  });
  final String examId;
  final String examName;
  final String termName;
  final double? obtainedMarks;
  final double totalMaxMarks;
  final double percentage;
  final List<SubjectScoreDetail> subjectScores;
}

class SubjectScoreDetail {
  const SubjectScoreDetail({
    required this.subjectName,
    required this.maxMarks,
    this.obtained,
  });
  final String subjectName;
  final double maxMarks;
  final double? obtained;
}

final annualResultsForYearProvider =
    FutureProvider.family<
      List<_AnnualRow>,
      ({String curriculum, String academicYearId})
    >((ref, arg) async {
      final examsRes = await ref
          .watch(examRepositoryProvider)
          .fetchExams(arg.curriculum);
      final exams = examsRes.getOrElse((f) => throw f);

      final termsList = await ref.watch(termsProvider.future);
      final yearTerms = termsList
          .where((t) => t.academicYearId == arg.academicYearId)
          .map((t) => t.name)
          .toSet();

      final filteredExams = exams
          .where((e) => yearTerms.contains(e.termName))
          .toList();

      final byStudent = <String, ({String name, double sum, int n})>{};
      for (final exam in filteredExams) {
        final results = await ref.watch(examResultsProvider(exam).future);
        for (final r in results) {
          final prev = byStudent[r.studentId];
          byStudent[r.studentId] = (
            name: r.studentName,
            sum: (prev?.sum ?? 0) + r.percentage,
            n: (prev?.n ?? 0) + 1,
          );
        }
      }

      final rows = [
        for (final e in byStudent.entries)
          _AnnualRow(
            studentName: e.value.name,
            examCount: e.value.n,
            averagePercent: e.value.n == 0 ? 0 : e.value.sum / e.value.n,
          ),
      ]..sort((a, b) => b.averagePercent.compareTo(a.averagePercent));
      return rows;
    });

final classResultsForYearProvider =
    FutureProvider.family<
      List<ClassResultSummary>,
      ({String curriculum, String academicYearId})
    >((ref, arg) async {
      final examsRes = await ref
          .watch(examRepositoryProvider)
          .fetchExams(arg.curriculum);
      final exams = examsRes.getOrElse((f) => throw f);

      final termsList = await ref.watch(termsProvider.future);
      final yearTerms = termsList
          .where((t) => t.academicYearId == arg.academicYearId)
          .map((t) => t.name)
          .toSet();

      final filteredExams = exams
          .where((e) => yearTerms.contains(e.termName))
          .toList();

      final classGroups = <String, List<Exam>>{};
      for (final e in filteredExams) {
        (classGroups[e.classId] ??= []).add(e);
      }

      final summaries = <ClassResultSummary>[];
      for (final entry in classGroups.entries) {
        final classId = entry.key;
        final classExams = entry.value;
        if (classExams.isEmpty) continue;

        final className = classExams.first.className;
        final studentSums = <String, double>{};
        final studentCounts = <String, int>{};

        for (final exam in classExams) {
          final results = await ref.watch(examResultsProvider(exam).future);
          for (final r in results) {
            studentSums[r.studentId] =
                (studentSums[r.studentId] ?? 0) + r.percentage;
            studentCounts[r.studentId] = (studentCounts[r.studentId] ?? 0) + 1;
          }
        }

        if (studentCounts.isEmpty) continue;

        double classSum = 0;
        int totalStudents = studentCounts.length;

        for (final studentId in studentCounts.keys) {
          final avg = studentSums[studentId]! / studentCounts[studentId]!;
          classSum += avg;
        }

        final classAverage = classSum / totalStudents;

        summaries.add(
          ClassResultSummary(
            classId: classId,
            className: className,
            studentCount: totalStudents,
            averagePercent: classAverage,
          ),
        );
      }

      return summaries;
    });

final examsForYearAndStudentProvider =
    FutureProvider.family<
      List<StudentExamResultDetail>,
      ({String curriculum, String academicYearId, String studentId})
    >((ref, arg) async {
      final examsRes = await ref
          .watch(examRepositoryProvider)
          .fetchExams(arg.curriculum);
      final exams = examsRes.getOrElse((f) => throw f);

      final termsList = await ref.watch(termsProvider.future);
      final yearTerms = termsList
          .where((t) => t.academicYearId == arg.academicYearId)
          .map((t) => t.name)
          .toSet();

      final filteredExams = exams
          .where((e) => yearTerms.contains(e.termName))
          .toList();

      final details = <StudentExamResultDetail>[];
      for (final exam in filteredExams) {
        final results = await ref.watch(examResultsProvider(exam).future);
        final studentResultList = results
            .where((r) => r.studentId == arg.studentId)
            .toList();
        if (studentResultList.isNotEmpty) {
          final studentResult = studentResultList.first;
          final scores = <SubjectScoreDetail>[];
          double obtainedSum = 0;
          double maxSum = 0;
          bool hasMarks = false;

          for (final score in studentResult.scores) {
            scores.add(
              SubjectScoreDetail(
                subjectName: score.subjectName,
                maxMarks: score.maxMarks,
                obtained: score.obtained,
              ),
            );
            if (score.obtained != null) {
              obtainedSum += score.obtained!;
              maxSum += score.maxMarks;
              hasMarks = true;
            }
          }

          details.add(
            StudentExamResultDetail(
              examId: exam.id,
              examName: exam.name,
              termName: exam.termName,
              obtainedMarks: hasMarks ? obtainedSum : null,
              totalMaxMarks: maxSum,
              percentage: hasMarks && maxSum > 0
                  ? (obtainedSum / maxSum) * 100
                  : 0.0,
              subjectScores: scores,
            ),
          );
        }
      }
      return details;
    });

class AnnualResultsPage extends ConsumerStatefulWidget {
  const AnnualResultsPage({super.key, required this.curriculumType});

  final String curriculumType;

  @override
  ConsumerState<AnnualResultsPage> createState() => _AnnualResultsPageState();
}

class _AnnualResultsPageState extends ConsumerState<AnnualResultsPage> {
  String? _selectedYearId;
  String? _selectedStudentId;
  int _activeTab = 0;

  @override
  Widget build(BuildContext context) {
    final yearsAsync = ref.watch(academicYearsProvider);

    return PageScaffold(
      title: '${curriculumLabel(widget.curriculumType)} Annual Result',
      subtitle:
          'Aggregated results, class summaries, and individual report cards.',
      child: yearsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) =>
            Center(child: Text('Error loading academic years: $err')),
        data: (years) {
          if (years.isEmpty) {
            return const EmptyState(
              icon: Icons.calendar_today_rounded,
              title: 'No academic years defined',
            );
          }

          // A year held in state can disappear when the calendar reloads, so
          // fall back to the first available one rather than throwing here.
          final yearObj = years.firstWhere(
            (y) => y.id == _selectedYearId,
            orElse: () => years.first,
          );
          final selectedYearId = yearObj.id;
          final yearLabel = yearObj.label;

          final rowsAsync = ref.watch(
            annualResultsForYearProvider((
              curriculum: widget.curriculumType,
              academicYearId: selectedYearId,
            )),
          );

          final classSummariesAsync = ref.watch(
            classResultsForYearProvider((
              curriculum: widget.curriculumType,
              academicYearId: selectedYearId,
            )),
          );

          final students = _curriculumStudents(widget.curriculumType);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: AppDropdownField<String>(
                      label: 'Select Academic Year',
                      value: selectedYearId,
                      items: [for (final y in years) (y.id, y.label)],
                      onChanged: (val) {
                        setState(() {
                          _selectedYearId = val;
                        });
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // The same segmented picker the Finance reports page uses, in
              // place of three outlined buttons that repainted their own
              // selected state. Long labels scroll sideways rather than
              // overflowing the row on a phone.
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: SegmentedButton<int>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(
                      value: 0,
                      label: Text('Annual Results'),
                      icon: Icon(Icons.table_chart_rounded, size: 18),
                    ),
                    ButtonSegment(
                      value: 1,
                      label: Text('Class Results'),
                      icon: Icon(Icons.group_work_rounded, size: 18),
                    ),
                    ButtonSegment(
                      value: 2,
                      label: Text('Student Report Card'),
                      icon: Icon(Icons.assignment_ind_rounded, size: 18),
                    ),
                  ],
                  selected: {_activeTab},
                  onSelectionChanged: (s) =>
                      setState(() => _activeTab = s.first),
                ),
              ),
              const SizedBox(height: 20),

              // PageScaffold scrolls its child, so this content must size to
              // its children. Expanded/IndexedStack here previously received
              // unbounded height and left the Annual Result page blank.
              if (_activeTab == 0)
                AsyncView<List<_AnnualRow>>(
                  value: rowsAsync,
                  refresh: annualResultsForYearProvider((
                    curriculum: widget.curriculumType,
                    academicYearId: selectedYearId,
                  )),
                  emptyIcon: Icons.emoji_events_rounded,
                  emptyTitle: 'No annual results recorded for $yearLabel',
                  builder: (rows) => AppDataTable<_AnnualRow>(
                    rows: rows,
                    columns: [
                      AppColumn(
                        label: 'Student',
                        cell: (r) =>
                            NameCell(r.studentName, icon: Icons.person_rounded),
                      ),
                      AppColumn(
                        label: 'Exams Taken',
                        numeric: true,
                        cell: (r) => CountCell(r.examCount),
                      ),
                      AppColumn(
                        label: 'Average %',
                        numeric: true,
                        cell: (r) => RateCell.percent(r.averagePercent),
                        sortBy: (r) => r.averagePercent,
                      ),
                      AppColumn(
                        label: 'Annual Grade',
                        // GradeCell, not StatusBadge.forStatus: the badge's
                        // status vocabulary has no entry for 'A+'/'B', so every
                        // grade came out as the same neutral grey pill.
                        cell: (r) => GradeCell(gradeFor(r.averagePercent, widget.curriculumType)),
                      ),
                    ],
                  ),
                )
              else if (_activeTab == 1)
                AsyncView<List<ClassResultSummary>>(
                  value: classSummariesAsync,
                  refresh: classResultsForYearProvider((
                    curriculum: widget.curriculumType,
                    academicYearId: selectedYearId,
                  )),
                  emptyIcon: Icons.analytics_rounded,
                  emptyTitle: 'No class metrics available for $yearLabel',
                  builder: (summaries) => AppDataTable<ClassResultSummary>(
                    rows: summaries,
                    columns: [
                      AppColumn(
                        label: 'Class Name',
                        cell: (c) =>
                            NameCell(c.className, icon: Icons.class_rounded),
                      ),
                      AppColumn(
                        label: 'Student Count',
                        numeric: true,
                        cell: (c) => CountCell(c.studentCount),
                      ),
                      AppColumn(
                        label: 'Class Average',
                        numeric: true,
                        cell: (c) => RateCell.percent(c.averagePercent),
                        sortBy: (c) => c.averagePercent,
                      ),
                      AppColumn(
                        label: 'Performance Status',
                        cell: (c) => GradeCell(gradeFor(c.averagePercent, widget.curriculumType)),
                      ),
                    ],
                  ),
                )
              else
                _buildStudentReportCardTab(students, selectedYearId),
            ],
          );
        },
      ),
    );
  }

  Widget _buildStudentReportCardTab(
    List<({String id, String name})> students,
    String yearId,
  ) {
    if (students.isEmpty) {
      return const EmptyState(
        icon: Icons.person_off_rounded,
        title: 'No students found in this curriculum',
      );
    }

    final selectedStudent = students.firstWhere(
      (s) => s.id == _selectedStudentId,
      orElse: () => students.first,
    );

    final examsFuture = ref.watch(
      examsForYearAndStudentProvider((
        curriculum: widget.curriculumType,
        academicYearId: yearId,
        studentId: selectedStudent.id,
      )),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: AppDropdownField<String>(
                label: 'Select Student to View Report Card',
                value: selectedStudent.id,
                items: [for (final s in students) (s.id, s.name)],
                onChanged: (val) {
                  setState(() {
                    _selectedStudentId = val;
                  });
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        AsyncView<List<StudentExamResultDetail>>(
          value: examsFuture,
          refresh: examsForYearAndStudentProvider((
            curriculum: widget.curriculumType,
            academicYearId: yearId,
            studentId: selectedStudent.id,
          )),
          emptyIcon: Icons.assignment_rounded,
          emptyTitle: 'No exam marks recorded for this student',
          builder: (examResults) {
            double totalSum = 0;
            int totalCount = 0;
            for (final res in examResults) {
              if (res.obtainedMarks != null && res.totalMaxMarks > 0) {
                totalSum += (res.obtainedMarks! / res.totalMaxMarks) * 100;
                totalCount++;
              }
            }
            final cumulativeAvg = totalCount == 0 ? 0.0 : totalSum / totalCount;

            return SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // The dashboards' own stat tiles instead of three bare
                  // label/value columns — same figures, the layout the rest of
                  // the portal already uses for a headline summary.
                  PageSection(
                    title: 'Academic Summary',
                    subtitle: selectedStudent.name,
                    child: StatCardGrid(
                      maxColumns: 3,
                      children: [
                        StatCard(
                          label: 'Exams Logged',
                          value: '$totalCount',
                          icon: Icons.assignment_turned_in_rounded,
                          showChevron: false,
                        ),
                        StatCard(
                          label: 'Cumulative Average',
                          value: formatPercent(cumulativeAvg),
                          icon: Icons.insights_rounded,
                          showChevron: false,
                        ),
                        StatCard(
                          label: 'Annual Grade',
                          value: gradeFor(cumulativeAvg, widget.curriculumType),
                          icon: Icons.workspace_premium_rounded,
                          showChevron: false,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  for (final r in examResults) ...[
                    AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // The exam's identity and its headline figures, in
                          // the same NameCell/badge vocabulary the tables use,
                          // rather than one long grey sentence of run-together
                          // values.
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Expanded(
                                child: NameCell(
                                  r.examName,
                                  subtitle: r.termName,
                                  icon: Icons.assignment_rounded,
                                ),
                              ),
                              MarksCell(
                                r.obtainedMarks,
                                r.totalMaxMarks,
                                strong: true,
                                curriculumType: widget.curriculumType,
                              ),
                              const SizedBox(width: 14),
                              GradeCell(gradeFor(r.percentage, widget.curriculumType)),
                            ],
                          ),
                          const SizedBox(height: 16),
                          AppDataTable<SubjectScoreDetail>(
                            rows: r.subjectScores,
                            columns: [
                              AppColumn(
                                label: 'Subject',
                                cell: (s) => NameCell(s.subjectName),
                              ),
                              AppColumn(
                                label: 'Marks',
                                numeric: true,
                                cell: (s) => MarksCell(s.obtained, s.maxMarks, curriculumType: widget.curriculumType),
                              ),
                              AppColumn(
                                label: 'Subject Grade',
                                cell: (s) => GradeCell(
                                  s.obtained == null
                                      ? '—'
                                      : gradeFor(
                                          (s.obtained! / s.maxMarks) * 100,
                                          widget.curriculumType,
                                        ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}
