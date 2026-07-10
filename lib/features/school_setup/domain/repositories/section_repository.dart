import '../entities/section.dart';

abstract class SectionRepository {
  Future<List<Section>> getSections();

  Future<void> addSection({required String name, String? description});

  Future<void> updateSection({
    required String id,
    required String name,
    String? description,
  });

  Future<void> setSectionStatus({required String id, required String status});
}