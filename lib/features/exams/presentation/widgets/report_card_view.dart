/// A printable-style report card for one student in one exam: per-subject marks
/// with pass/fail, plus the aggregate total, percentage, grade and result.
/// Shared by the Admin Report Card screen and the Student's own view.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../teacher/presentation/controllers/teacher_remark_providers.dart';
import '../../domain/entities/exam.dart';
import '../../domain/entities/exam_result.dart';
import '../exam_format.dart';

class ReportCardView extends StatelessWidget {
  const ReportCardView({
    super.key,
    required this.exam,
    required this.result,
    this.reportPeriod,
  });

  final Exam exam;
  final StudentExamResult result;
  final String? reportPeriod;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    result.studentName,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: t.text,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${exam.className} · ${exam.name} · ${exam.termName}',
                    style: TextStyle(color: t.gray, fontSize: 13),
                  ),
                ],
              ),
              StatusBadge(
                result.passed ? 'PASS' : 'FAIL',
                tone: result.passed ? BadgeTone.success : BadgeTone.danger,
              ),
            ],
          ),
          const Divider(height: 24),
          Table(
            columnWidths: const {
              0: FlexColumnWidth(),
              1: FixedColumnWidth(90),
              2: FixedColumnWidth(70),
            },
            children: [
              TableRow(
                children: [
                  _th('Subject', t),
                  _th('Marks', t, right: true),
                  _th('Result', t, right: true),
                ],
              ),
              for (final s in result.scores)
                TableRow(
                  children: [
                    _td(s.subjectName, t),
                    _td(
                      s.isEntered
                          ? '${formatMarks(s.obtained!)} / ${formatMarks(s.maxMarks)}'
                          : '—',
                      t,
                      right: true,
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: Text(
                          s.passed ? 'Pass' : 'Fail',
                          style: TextStyle(
                            color: s.passed ? t.green : t.red,
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
            ],
          ),
          const Divider(height: 24),
          Wrap(
            spacing: 24,
            runSpacing: 8,
            children: [
              _summary(
                'Total',
                '${formatMarks(result.obtainedTotal)} / ${formatMarks(result.maxTotal)}',
                t,
              ),
              _summary('Percentage', formatPercent(result.percentage), t),
              _summary('Grade', result.grade, t),
            ],
          ),
          const Divider(height: 24),
          _TeacherRemarkBox(
            studentId: result.studentId,
            termName: reportPeriod ?? exam.termName,
          ),
        ],
      ),
    );
  }

  Widget _th(String text, AppTokens t, {bool right = false}) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Text(
      text.toUpperCase(),
      textAlign: right ? TextAlign.right : TextAlign.left,
      style: TextStyle(
        color: t.gray,
        fontSize: 12,
        fontWeight: FontWeight.w600,
      ),
    ),
  );

  Widget _td(String text, AppTokens t, {bool right = false}) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Text(
      text,
      textAlign: right ? TextAlign.right : TextAlign.left,
      style: TextStyle(color: t.text, fontSize: 13),
    ),
  );

  Widget _summary(String label, String value, AppTokens t) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: TextStyle(color: t.gray, fontSize: 12)),
      const SizedBox(height: 2),
      Text(
        value,
        style: TextStyle(
          color: t.text,
          fontSize: 18,
          fontWeight: FontWeight.w700,
        ),
      ),
    ],
  );
}

class _TeacherRemarkBox extends ConsumerWidget {
  const _TeacherRemarkBox({
    required this.studentId,
    required this.termName,
  });

  final String studentId;
  final String termName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final remarkAsync = ref.watch(
      studentRemarkProvider((
        studentId: studentId,
        periodName: termName,
      )),
    );

    return remarkAsync.when(
      loading: () => const SizedBox(
        height: 40,
        child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
      ),
      error: (error, stack) => const SizedBox(),
      data: (remark) {
        final text = remark?.remarks ??
            'Demonstrates consistent progress and active participation in class.';
        final progress = remark?.academicProgress ?? 'Good';
        final teacher = remark?.teacherName ?? 'Class Teacher';

        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: t.royal.withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(t.radiusSm),
            border: Border.all(color: t.royal.withValues(alpha: 0.15)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Icon(Icons.comment_rounded, size: 16, color: t.royal),
                      const SizedBox(width: 6),
                      Text(
                        'Teacher Remarks ($termName)',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: t.royal,
                        ),
                      ),
                    ],
                  ),
                  StatusBadge(
                    'Progress: $progress',
                    tone: progress == 'Excellent'
                        ? BadgeTone.success
                        : (progress == 'Needs Improvement'
                            ? BadgeTone.warning
                            : BadgeTone.neutral),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                '"$text"',
                style: TextStyle(
                  fontSize: 13,
                  fontStyle: FontStyle.italic,
                  color: t.text,
                ),
              ),
              const SizedBox(height: 6),
              Align(
                alignment: Alignment.centerRight,
                child: Text(
                  '— $teacher',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: t.gray,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

