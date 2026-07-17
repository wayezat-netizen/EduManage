import '../entities/section.dart';

abstract class SectionRepository {
  Future<List<Section>> getSections();

  Future<void> addSection({
    required String name,
    required String description,
    String? vicePrincipalId,
    String? vicePrincipalName,
    String? groupType,
    required DateTime createdAt,
  });

  Future<void> updateSection({
    required String id,
    required String name,
    required String description,
    required String status,
    String? vicePrincipalId,
    String? vicePrincipalName,
    String? groupType,
    DateTime? createdAt,
  });
}
