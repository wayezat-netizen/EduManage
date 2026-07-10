import '../entities/school_class.dart';

abstract class ClassRepository {
  Future<List<SchoolClass>> getClasses();
  Future<void> addClass({required String name, required String sectionId});
  Future<void> updateClass({
    required String id,
    required String name,
    required String sectionId,
  });
  Future<void> deleteClass(String id);
}