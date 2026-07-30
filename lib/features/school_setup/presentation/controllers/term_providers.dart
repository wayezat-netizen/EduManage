import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/term.dart';
import '../../domain/repositories/term_repository.dart';

/// Temporary offline mock — keeps terms in memory instead of hitting Supabase.
/// Data resets every time the app restarts.
class MockTermRepository implements TermRepository {
  final List<Term> _terms = [
    Term(
      id: '1',
      schoolId: 'local-school-1',
      academicYearId: 'academic-year-2026',
      academicYearName: '2026-2027',
      name: 'First Term (Mid Term 2026-27)',
      createdAt: DateTime.now(),
    ),
    Term(
      id: '2',
      schoolId: 'local-school-1',
      academicYearId: 'academic-year-2026',
      academicYearName: '2026-2027',
      name: 'Annual term (Final Term 2026-27)',
      createdAt: DateTime.now(),
    ),
  ];

  @override
  Future<List<Term>> getTerms() async {
    await Future.delayed(const Duration(milliseconds: 300));
    return List.unmodifiable(_terms);
  }

  @override
  Future<void> addTerm({
    required String name,
    required String academicYearId,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    await Future.delayed(const Duration(milliseconds: 300));
    _terms.add(
      Term(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        schoolId: 'local-school-1',
        academicYearId: academicYearId,
        name: name,
        startDate: startDate,
        endDate: endDate,
        createdAt: DateTime.now(),
      ),
    );
  }

  @override
  Future<void> updateTerm({
    required String id,
    required String name,
    required String academicYearId,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    await Future.delayed(const Duration(milliseconds: 300));
    final index = _terms.indexWhere((t) => t.id == id);
    if (index != -1) {
      _terms[index] = _terms[index].copyWith(
        name: name,
        academicYearId: academicYearId,
        startDate: startDate,
        endDate: endDate,
      );
    }
  }

  @override
  Future<void> deleteTerm(String id) async {
    await Future.delayed(const Duration(milliseconds: 300));
    _terms.removeWhere((t) => t.id == id);
  }
}

final termRepositoryProvider = Provider<TermRepository>((ref) {
  return MockTermRepository();
});

final termsProvider = FutureProvider.autoDispose<List<Term>>((ref) async {
  return ref.watch(termRepositoryProvider).getTerms();
});
