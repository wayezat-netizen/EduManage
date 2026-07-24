/// Shared curriculum-parameterised exam pages:
///  • [SubjectCatalogPage] — list + add subjects for a curriculum (serves
///    Board's "Board Subjects"/"Add Board Subject" and Cambridge's "Subjects"/
///    "Add Subjects"), one implementation.
///  • [AnnualResultsPage] — a student's aggregate result across all of a
///    curriculum's exams (serves every curriculum's "Annual Result(s)" leaf).
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../attendance/data/repositories/mock/mock_attendance_data.dart'
    as roster;
import '../../domain/entities/exam.dart';
import '../../domain/entities/exam_result.dart';
import '../controllers/exam_providers.dart';
import '../exam_format.dart';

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
            AppColumn(label: 'Subject', cell: (s) => Text(s.subjectName)),
            AppColumn(
              label: 'Max Marks',
              numeric: true,
              cell: (s) => Text(formatMarks(s.maxMarks)),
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

List<({String id, String name})> _curriculumStudents(String curriculum) {
  final ids = roster.seedClasses
      .where((c) => c.curriculumType == curriculum)
      .map((c) => c.id)
      .toSet();
  return [
    for (final entry in roster.seedRosters().entries)
      if (ids.contains(entry.key))
        for (final s in entry.value) (id: s.studentId, name: s.studentName),
  ];
}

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

final annualResultsForYearProvider = FutureProvider.family<List<_AnnualRow>, ({String curriculum, String academicYearId})>((ref, arg) async {
  final examsRes = await ref.watch(examRepositoryProvider).fetchExams(arg.curriculum);
  final exams = examsRes.getOrElse((f) => throw f);

  final termsList = await ref.watch(termsProvider.future);
  final yearTerms = termsList.where((t) => t.academicYearId == arg.academicYearId).map((t) => t.name).toSet();

  final filteredExams = exams.where((e) => yearTerms.contains(e.termName)).toList();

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

final classResultsForYearProvider = FutureProvider.family<List<ClassResultSummary>, ({String curriculum, String academicYearId})>((ref, arg) async {
  final examsRes = await ref.watch(examRepositoryProvider).fetchExams(arg.curriculum);
  final exams = examsRes.getOrElse((f) => throw f);

  final termsList = await ref.watch(termsProvider.future);
  final yearTerms = termsList.where((t) => t.academicYearId == arg.academicYearId).map((t) => t.name).toSet();

  final filteredExams = exams.where((e) => yearTerms.contains(e.termName)).toList();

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
        studentSums[r.studentId] = (studentSums[r.studentId] ?? 0) + r.percentage;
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

final examsForYearAndStudentProvider = FutureProvider.family<List<StudentExamResultDetail>, ({String curriculum, String academicYearId, String studentId})>((ref, arg) async {
  final examsRes = await ref.watch(examRepositoryProvider).fetchExams(arg.curriculum);
  final exams = examsRes.getOrElse((f) => throw f);

  final termsList = await ref.watch(termsProvider.future);
  final yearTerms = termsList.where((t) => t.academicYearId == arg.academicYearId).map((t) => t.name).toSet();

  final filteredExams = exams.where((e) => yearTerms.contains(e.termName)).toList();

  final details = <StudentExamResultDetail>[];
  for (final exam in filteredExams) {
    final results = await ref.watch(examResultsProvider(exam).future);
    final studentResultList = results.where((r) => r.studentId == arg.studentId).toList();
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
          percentage: hasMarks && maxSum > 0 ? (obtainedSum / maxSum) * 100 : 0.0,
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
      subtitle: 'Aggregated results, class summaries, and individual report cards.',
      child: yearsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text('Error loading academic years: $err')),
        data: (years) {
          if (years.isEmpty) {
            return const EmptyState(
              icon: Icons.calendar_today_rounded,
              title: 'No academic years defined',
            );
          }

          final selectedYearId = _selectedYearId ?? years.first.id;
          final yearObj = years.firstWhere((y) => y.id == selectedYearId);
          final yearLabel = yearObj.label;

          final rowsAsync = ref.watch(annualResultsForYearProvider((
            curriculum: widget.curriculumType,
            academicYearId: selectedYearId,
          )));

          final classSummariesAsync = ref.watch(classResultsForYearProvider((
            curriculum: widget.curriculumType,
            academicYearId: selectedYearId,
          )));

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
                      items: [
                        for (final y in years) (y.id, y.label),
                      ],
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

              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _tabButton(0, 'Annual Results Table', Icons.table_chart_rounded),
                  _tabButton(1, 'Class Results', Icons.group_work_rounded),
                  _tabButton(2, 'Student Report Card', Icons.assignment_ind_rounded),
                ],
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
                          AppColumn(label: 'Student', cell: (r) => Text(r.studentName)),
                          AppColumn(
                            label: 'Exams Taken',
                            numeric: true,
                            cell: (r) => Text('${r.examCount}'),
                          ),
                          AppColumn(
                            label: 'Average %',
                            numeric: true,
                            cell: (r) => Text(formatPercent(r.averagePercent)),
                            sortBy: (r) => r.averagePercent,
                          ),
                          AppColumn(
                            label: 'Annual Grade',
                            cell: (r) => StatusBadge.forStatus(gradeFor(r.averagePercent)),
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
                          AppColumn(label: 'Class Name', cell: (c) => Text(c.className)),
                          AppColumn(
                            label: 'Student Count',
                            numeric: true,
                            cell: (c) => Text('${c.studentCount}'),
                          ),
                          AppColumn(
                            label: 'Class Average',
                            numeric: true,
                            cell: (c) => Text(formatPercent(c.averagePercent)),
                            sortBy: (c) => c.averagePercent,
                          ),
                          AppColumn(
                            label: 'Performance Status',
                            cell: (c) => StatusBadge.forStatus(gradeFor(c.averagePercent)),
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

  Widget _tabButton(int index, String label, IconData icon) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final isSelected = _activeTab == index;
    return OutlinedButton.icon(
      onPressed: () {
        setState(() {
          _activeTab = index;
        });
      },
      icon: Icon(icon, size: 16),
      label: Text(label),
      style: OutlinedButton.styleFrom(
        foregroundColor: isSelected ? Colors.white : t.navy,
        backgroundColor: isSelected ? t.navy : Colors.transparent,
        side: BorderSide(color: t.navy),
      ),
    );
  }

  Widget _buildStudentReportCardTab(List<({String id, String name})> students, String yearId) {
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

    final examsFuture = ref.watch(examsForYearAndStudentProvider((
      curriculum: widget.curriculumType,
      academicYearId: yearId,
      studentId: selectedStudent.id,
    )));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: AppDropdownField<String>(
                label: 'Select Student to View Report Card',
                value: selectedStudent.id,
                items: [
                  for (final s in students) (s.id, s.name),
                ],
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
                    AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'Academic Summary - ${selectedStudent.name}',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [
                              _summaryMetric('Exams Logged', '$totalCount'),
                              _summaryMetric('Cumulative Average', formatPercent(cumulativeAvg)),
                              Column(
                                children: [
                                  const Text('Annual Grade', style: TextStyle(fontWeight: FontWeight.w600)),
                                  const SizedBox(height: 4),
                                  StatusBadge.forStatus(gradeFor(cumulativeAvg)),
                                ],
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    for (final r in examResults) ...[
                      AppCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              r.examName,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Term: ${r.termName} · Obtained: ${r.obtainedMarks?.toStringAsFixed(1) ?? '—'} / ${r.totalMaxMarks.toStringAsFixed(1)} (${formatPercent(r.percentage)})',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey[600],
                              ),
                            ),
                            const SizedBox(height: 16),
                            AppDataTable<SubjectScoreDetail>(
                              rows: r.subjectScores,
                              columns: [
                            AppColumn(label: 'Subject', cell: (s) => Text(s.subjectName)),
                            AppColumn(
                              label: 'Max Marks',
                              numeric: true,
                              cell: (s) => Text(s.maxMarks.toStringAsFixed(0)),
                            ),
                            AppColumn(
                              label: 'Obtained Marks',
                              numeric: true,
                              cell: (s) => Text(s.obtained?.toStringAsFixed(1) ?? '—'),
                            ),
                            AppColumn(
                              label: 'Subject Grade',
                              cell: (s) {
                                final pct = s.obtained != null ? (s.obtained! / s.maxMarks) * 100 : 0.0;
                                return StatusBadge.forStatus(s.obtained != null ? gradeFor(pct) : '—');
                              },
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

  Widget _summaryMetric(String label, String val) {
    return Column(
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        Text(val, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
      ],
    );
  }
}
