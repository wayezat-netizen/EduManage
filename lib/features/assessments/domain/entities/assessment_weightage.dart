/// The institute-wide contribution of each assessment category to a final
/// result. The total is deliberately validated by the repository, not a UI.
library;

import 'package:freezed_annotation/freezed_annotation.dart';

part 'assessment_weightage.freezed.dart';

@freezed
class AssessmentWeightage with _$AssessmentWeightage {
  const factory AssessmentWeightage({
    required double quizzes,
    required double assignments,
    required double terms,
    required DateTime updatedAt,
  }) = _AssessmentWeightage;

  const AssessmentWeightage._();

  double get total => quizzes + assignments + terms;
  bool get isValid => (total - 100).abs() < 0.001;

  static AssessmentWeightage defaults() => AssessmentWeightage(
    quizzes: 20,
    assignments: 10,
    terms: 70,
    updatedAt: DateTime.now(),
  );
}
