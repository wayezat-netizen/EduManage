import '../entities/term.dart';

abstract class TermRepository {
  Future<List<Term>> getTerms();

  Future<void> addTerm({
    required String name,
    required String academicYearId,
    DateTime? startDate,
    DateTime? endDate,
  });

  Future<void> updateTerm({
    required String id,
    required String name,
    required String academicYearId,
    DateTime? startDate,
    DateTime? endDate,
  });

  Future<void> deleteTerm(String id);
}
