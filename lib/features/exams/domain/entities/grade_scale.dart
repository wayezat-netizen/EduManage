/// The grading scale, in one place.
///
/// The performance reports print their scale as a legend at the foot of the
/// page, so the letters the tables show and the letters the legend describes
/// have to come from the same definition — two hand-maintained copies is how
/// a report ends up contradicting itself.
///
/// [GradeScale.standard] is the scale the Examination module has always
/// applied; changing the school's thresholds now means editing that one list,
/// and every table, card and legend follows.
///
/// Pure Dart: no Flutter, no Supabase.
library;

/// One band of a [GradeScale]: everything from [minPercent] up to (but not
/// including) the next band's minimum earns [letter].
class GradeBand {
  const GradeBand(this.letter, this.minPercent);

  final String letter;
  final double minPercent;
}

class GradeScale {
  /// [bands] must be ordered from the highest minimum down to the lowest; the
  /// last band is the floor and matches anything below the one above it.
  const GradeScale(this.bands);

  final List<GradeBand> bands;

  /// The seven-grade scale used across the Examination module (pass mark 40%).
  /// `R` is "reappear" rather than `F`.
  static const standard = GradeScale([
    GradeBand('A+', 90),
    GradeBand('A', 80),
    GradeBand('B+', 70),
    GradeBand('B', 60),
    GradeBand('C', 50),
    GradeBand('D', 40),
    GradeBand('R', 0),
  ]);

  /// Letter grade for a 0–100 percentage.
  String gradeFor(double percentage) {
    for (final band in bands) {
      if (percentage >= band.minPercent) return band.letter;
    }
    return bands.last.letter;
  }

  /// The legend line: `A+ (90-100), A (80-89), … R (0-39)`, built from the
  /// same bands the grades come from.
  List<({String letter, String range})> get legend {
    final out = <({String letter, String range})>[];
    for (var i = 0; i < bands.length; i++) {
      final min = bands[i].minPercent;
      // One below the band above it — the top band runs to 100.
      final max = i == 0 ? 100.0 : bands[i - 1].minPercent - 1;
      out.add((
        letter: bands[i].letter,
        range: '${_n(min)}-${_n(max)}',
      ));
    }
    return out;
  }

  static String _n(double v) => v.toStringAsFixed(0);
}
