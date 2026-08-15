/// The two table cells the Examination module needs on top of the shared kit in
/// `core/widgets/table_cells.dart` (`NameCell`, `ValueCell`, `CountCell`,
/// `DateCell`, `TagCell`, `RateCell`, `RowActions` — use those for everything
/// else).
///
/// Exam tables used to render a score as a bare `Text('72 / 100')`, which gave
/// the mark and its denominator identical weight in proportional digits, so a
/// column of scores never lined up and the eye had to re-read the whole string
/// to find the number that mattered. The grade was a plain letter for the same
/// reason. These render existing values only — no cell computes a grade,
/// filters or fetches anything; [gradeFor] stays the single grading authority.
library;

import 'package:flutter/material.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../domain/entities/exam_result.dart';
import '../exam_format.dart';

/// One score as `72`/`100` — the obtained mark in tabular figures at full ink,
/// the maximum trailing it small and muted. Renders an em dash when the mark
/// has not been entered, so "not marked yet" reads as blank rather than a zero.
class MarksCell extends StatelessWidget {
  const MarksCell(
    this.obtained,
    this.maxMarks, {
    super.key,
    this.strong = false,
    this.curriculumType = CurriculumType.middle,
  });

  /// Null until the mark is entered.
  final double? obtained;
  final double maxMarks;

  /// Heavier weight for a row total, as opposed to a per-subject score.
  final bool strong;

  final String curriculumType;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final value = obtained;
    if (value == null) {
      return Text('—', style: TextStyle(fontSize: 13, color: t.grayLt));
    }
    // Below the pass mark the figure itself carries the warning — the same red
    // the Result column uses, so a scan down the marks agrees with the badges.
    final failing = maxMarks > 0 && (value / maxMarks) * 100 < passPercentageFor(curriculumType);
    return Row(
      mainAxisSize: MainAxisSize.min,
      textBaseline: TextBaseline.alphabetic,
      crossAxisAlignment: CrossAxisAlignment.baseline,
      children: [
        Text(
          formatMarks(value),
          style: TextStyle(
            fontSize: 13,
            height: 1.25,
            fontWeight: strong ? FontWeight.w700 : FontWeight.w600,
            letterSpacing: -0.1,
            color: failing ? t.red : t.text,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        Text(
          ' / ${formatMarks(maxMarks)}',
          style: TextStyle(
            fontSize: 11,
            color: t.grayLt,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

/// A letter grade as a toned pill. The scale is ordered, so the tone is too —
/// a column of grades should sort visually the way it sorts numerically, which
/// a single neutral badge for every letter never did.
class GradeCell extends StatelessWidget {
  const GradeCell(this.grade, {super.key});

  /// A value from [gradeFor] — `A+`, `A`, `B+`, `B`, `C`, `D`, `R`.
  final String grade;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    final g = grade.trim();
    if (g.isEmpty || g == '—') {
      return Text('—', style: TextStyle(fontSize: 13, color: t.grayLt));
    }
    final tone = switch (g) {
      'A*' || 'A-1' || 'A+' || 'A' => t.green,
      'B+' || 'B' => t.royal,
      'C' => t.amber,
      'D' || 'E' => t.gold,
      _ => t.red,
    };
    return Container(
      width: 34,
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(vertical: 3.5),
      decoration: BoxDecoration(
        color: tone.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(7),
        border: Border.all(color: tone.withValues(alpha: 0.22)),
      ),
      child: Text(
        g,
        style: TextStyle(
          fontSize: 11.5,
          height: 1.2,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.2,
          color: tone,
        ),
      ),
    );
  }
}
