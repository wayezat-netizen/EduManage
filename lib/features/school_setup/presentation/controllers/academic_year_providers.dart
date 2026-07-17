import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/academic_year.dart';
import '../../domain/repositories/academic_year_repository.dart';

/// Temporary offline mock — keeps academic years in memory instead of hitting Supabase.
/// Data resets every time the app restarts.
class MockAcademicYearRepository implements AcademicYearRepository {
  /// Pre-populate the year selector so an administrator can create terms for
  /// any school session from 1998-1999 through 2039-2040.
  final List<AcademicYear> _years = List.generate(42, (index) {
    final startYear = 1998 + index;
    final endYear = startYear + 1;
    return AcademicYear(
      id: 'academic-year-$startYear',
      schoolId: 'local-school-1',
      name: '$startYear-$endYear',
      startDate: DateTime(startYear, 7, 1),
      endDate: DateTime(endYear, 6, 30),
      isCurrent: startYear == 2026,
      createdAt: DateTime.now(),
    );
  });

  @override
  Future<List<AcademicYear>> getAcademicYears() async {
    await Future.delayed(const Duration(milliseconds: 300));
    return List.unmodifiable(_years);
  }

  @override
  Future<void> addAcademicYear({
    required String name,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    await Future.delayed(const Duration(milliseconds: 300));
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
    await Future.delayed(const Duration(milliseconds: 300));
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
    await Future.delayed(const Duration(milliseconds: 300));
    for (var i = 0; i < _years.length; i++) {
      _years[i] = _years[i].copyWith(isCurrent: _years[i].id == id);
    }
  }

  @override
  Future<void> deleteAcademicYear(String id) async {
    await Future.delayed(const Duration(milliseconds: 300));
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
