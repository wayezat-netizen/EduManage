import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/academic_year.dart';
import '../../domain/repositories/academic_year_repository.dart';

/// Temporary offline mock — keeps academic years in memory instead of hitting Supabase.
/// Data resets every time the app restarts.
class MockAcademicYearRepository implements AcademicYearRepository {
  /// The demo starts with the current school session only. Administrators can
  /// add another year when the school needs it.
  final List<AcademicYear> _years = [
    AcademicYear(
      id: 'academic-year-2026',
      schoolId: 'local-school-1',
      name: '2026-2027',
      startDate: DateTime(2026, 7, 1),
      endDate: DateTime(2027, 6, 30),
      isCurrent: true,
      createdAt: DateTime.now(),
    ),
  ];

  @override
  Future<List<AcademicYear>> getAcademicYears() async {

    return List.unmodifiable(_years);
  }

  @override
  Future<void> addAcademicYear({
    required String name,
    DateTime? startDate,
    DateTime? endDate,
  }) async {

    _years.add(
      AcademicYear(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        schoolId: 'local-school-1',
        name: name,
        startDate: startDate,
        endDate: endDate,
        isCurrent: false,
        createdAt: DateTime.now(),
      ),
    );
  }

  @override
  Future<void> updateAcademicYear({
    required String id,
    required String name,
    DateTime? startDate,
    DateTime? endDate,
  }) async {

    final index = _years.indexWhere((y) => y.id == id);
    if (index != -1) {
      _years[index] = _years[index].copyWith(
        name: name,
        startDate: startDate,
        endDate: endDate,
      );
    }
  }

  @override
  Future<void> setCurrent(String id) async {

    for (var i = 0; i < _years.length; i++) {
      _years[i] = _years[i].copyWith(isCurrent: _years[i].id == id);
    }
  }

  @override
  Future<void> deleteAcademicYear(String id) async {

    _years.removeWhere((y) => y.id == id);
  }
}

final academicYearRepositoryProvider = Provider<AcademicYearRepository>((ref) {
  return MockAcademicYearRepository();
});

final academicYearsProvider = FutureProvider.autoDispose<List<AcademicYear>>((
  ref,
) async {
  return ref.watch(academicYearRepositoryProvider).getAcademicYears();
});
