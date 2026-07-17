import '../entities/academic_year.dart';

abstract class AcademicYearRepository {
  Future<List<AcademicYear>> getAcademicYears();

  Future<void> addAcademicYear({
    required String name,
    DateTime? startDate,
    DateTime? endDate,
  });

  Future<void> updateAcademicYear({
    required String id,
    required String name,
    DateTime? startDate,
    DateTime? endDate,
  });

  Future<void> setCurrent(String id);

  Future<void> deleteAcademicYear(String id);
}
