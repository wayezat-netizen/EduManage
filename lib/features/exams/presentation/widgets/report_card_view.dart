/// A printable-style report card for one student in one exam: per-subject marks
/// with pass/fail, plus the aggregate total, percentage, grade and result.
/// Shared by the Admin Report Card screen and the Student's own view.
library;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/widgets.dart';
import '../../domain/entities/exam.dart';
import '../../domain/entities/exam_result.dart';
import '../exam_format.dart';

class ReportCardView extends StatelessWidget {
  const ReportCardView({super.key, required this.exam, required this.result});

  final Exam exam;
  final StudentExamResult result;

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
              _summary('Total',
                  '${formatMarks(result.obtainedTotal)} / ${formatMarks(result.maxTotal)}', t),
              _summary('Percentage', formatPercent(result.percentage), t),
              _summary('Grade', result.grade, t),
            ],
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
