/// The grade key printed at the foot of every performance report, built from
/// the same [GradeScale] the tables grade with — so the legend can never
/// describe a scale the marks were not graded on.
library;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../domain/entities/grade_scale.dart';

class GradeLegend extends StatelessWidget {
  const GradeLegend({
    super.key,
    this.scale = GradeScale.standard,
    this.trailing = const [],
  });

  final GradeScale scale;

  /// Extra facts the reference sheets print on the same line, e.g. the total
  /// attendance days for the month and the term.
  final List<String> trailing;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<AppTokens>()!;
    // One space after the comma, never a line break mid-band: the key reads as
    // a single sentence even when it wraps onto a phone.
    final bands = scale.legend
        .map((b) => '${b.letter} (${b.range})')
        .join(',  ');

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: t.bg2,
        borderRadius: BorderRadius.circular(t.radiusSm),
        border: Border.all(color: t.border),
      ),
      child: Wrap(
        spacing: 20,
        runSpacing: 6,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(
            'Grades:',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: t.royal,
            ),
          ),
          Text(bands, style: TextStyle(fontSize: 12, color: t.text)),
          for (final line in trailing)
            Text(
              line,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: t.gray,
              ),
            ),
        ],
      ),
    );
  }
}
