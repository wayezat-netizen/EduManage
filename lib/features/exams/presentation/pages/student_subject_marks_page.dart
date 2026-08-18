import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../attendance/presentation/controllers/attendance_summary_providers.dart';
import '../../../student/presentation/controllers/student_providers.dart'
    as student_ctrl;
import '../controllers/student_subject_marks_providers.dart';
import '../widgets/exam_cells.dart';

class StudentSubjectMarksPage extends ConsumerStatefulWidget {
  const StudentSubjectMarksPage({super.key});

  @override
  ConsumerState<StudentSubjectMarksPage> createState() =>
      _StudentSubjectMarksPageState();
}

class _StudentSubjectMarksPageState
    extends ConsumerState<StudentSubjectMarksPage> {
  String? _selectedSubject;

  @override
  Widget build(BuildContext context) {
    final studentId = ref.watch(student_ctrl.currentStudentIdProvider);
    final bundlesAsync = ref.watch(studentAllSubjectMarksProvider(studentId));
    final studentAsync = ref.watch(student_ctrl.currentStudentProvider);

    return PageScaffold(
      title: 'Marks & Grades',
      subtitle: 'Pick a subject to see every term, quiz and assignment mark.',
      child: bundlesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => EmptyState(
          icon: Icons.error_outline_rounded,
          title: 'Could not load marks',
          message: '$e',
        ),
        data: (bundles) {
          if (bundles.isEmpty) {
            return const EmptyState(
              icon: Icons.grade_rounded,
              title: 'No marks recorded yet',
            );
          }
          _selectedSubject ??= bundles.first.subjectName;
          final selected = bundles.firstWhere(
            (b) => b.subjectName == _selectedSubject,
            orElse: () => bundles.first,
          );

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              studentAsync.maybeWhen(
                data: (student) => student == null
                    ? const SizedBox.shrink()
                    : _EligibilityStrip(
                        classId: student.classId,
                        studentId: studentId,
                      ),
                orElse: () => const SizedBox.shrink(),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: 280,
                child: AppDropdownField<String>(
                  label: 'Subject',
                  value: selected.subjectName,
                  items: [
                    for (final b in bundles) (b.subjectName, b.subjectName),
                  ],
                  onChanged: (v) => setState(() => _selectedSubject = v),
                ),
              ),
              const SizedBox(height: 20),
              _SubjectMarksSection(
                title: 'Term & Exam Marks',
                rows: selected.examMarks,
                showTerm: true,
              ),
              const SizedBox(height: 16),
              _SubjectMarksSection(
                title: 'Quizzes & Assignments',
                rows: selected.assignmentMarks,
                showTerm: false,
              ),
            ],
          );
        },
      ),
    );
  }
}

class _EligibilityStrip extends ConsumerWidget {
  const _EligibilityStrip({required this.classId, required this.studentId});
  final String? classId;
  final String studentId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (classId == null) return const SizedBox.shrink();
    final t = Theme.of(context).extension<AppTokens>()!;
    final eligAsync = ref.watch(
      studentAttendanceEligibilityProvider((
        studentId: studentId,
        classId: classId!,
      )),
    );
    return eligAsync.maybeWhen(
      data: (e) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: e.isEligible ? t.greenLt : t.redLt,
          borderRadius: BorderRadius.circular(t.radiusSm),
        ),
        child: Row(
          children: [
            Icon(
              e.isEligible ? Icons.check_circle_rounded : Icons.warning_rounded,
              size: 16,
              color: e.isEligible ? t.green : t.red,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                e.isEligible
                    ? 'Attendance ${e.percentage.toStringAsFixed(0)}% — eligible for the exam hall.'
                    : 'Attendance ${e.percentage.toStringAsFixed(0)}% — below 75%, not eligible for the exam hall.',
                style: TextStyle(
                  fontSize: 12,
                  color: e.isEligible ? t.green : t.red,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
      orElse: () => const SizedBox.shrink(),
    );
  }
}

class _SubjectMarksSection extends StatelessWidget {
  const _SubjectMarksSection({
    required this.title,
    required this.rows,
    required this.showTerm,
  });
  final String title;
  final List<SubjectExamMark> rows;
  final bool showTerm;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            color: t.text,
            fontWeight: FontWeight.w700,
            fontSize: 14,
          ),
        ),
        const SizedBox(height: 10),
        if (rows.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(
              'Nothing recorded yet.',
              style: TextStyle(color: t.gray),
            ),
          )
        else
          AppDataTable<SubjectExamMark>(
            rows: rows,
            columns: [
              if (showTerm)
                AppColumn(label: 'Term', cell: (r) => TagCell(r.termName)),
              AppColumn(label: 'Exam', cell: (r) => NameCell(r.examName)),
              AppColumn(
                label: 'Marks',
                numeric: true,
                cell: (r) => MarksCell(r.obtained, r.maxMarks, curriculumType: r.curriculumType),
              ),
              AppColumn(
                label: 'Percentage',
                numeric: true,
                cell: (r) => r.isEntered
                    ? RateCell.percent(r.percent)
                    : const ValueCell(null),
              ),
            ],
          ),
      ],
    );
  }
}
