import 'package:supabase_flutter/supabase_flutter.dart';

import '../../entities/section.dart';
import '../section_repository.dart';

class SupabaseSectionRepository implements SectionRepository {
  SupabaseSectionRepository(this._client);
  final SupabaseClient _client;

  @override
  Future<List<Section>> getSections() async {
    final sectionRows = await _client.from('sections').select().order('name');
    final classRows =
        await _client.from('classes').select('section_id, student_count');

    final classCounts = <String, int>{};
    final studentCounts = <String, int>{};
    for (final c in (classRows as List).cast<Map<String, dynamic>>()) {
      final sid = c['section_id'] as String?;
      if (sid == null) continue;
      classCounts[sid] = (classCounts[sid] ?? 0) + 1;
      studentCounts[sid] =
          (studentCounts[sid] ?? 0) + ((c['student_count'] as num?)?.toInt() ?? 0);
    }

    return (sectionRows as List).cast<Map<String, dynamic>>().map((m) {
      final section = Section.fromJson(m);
      return section.copyWith(
        classes: classCounts[section.id] ?? 0,
        students: studentCounts[section.id] ?? 0,
      );
    }).toList();
  }

  @override
  Future<void> addSection({required String name, String? description}) async {
    await _client.from('sections').insert({
      'name': name,
      'description': description,
      'status': 'active',
    });
  }

  @override
  Future<void> updateSection({
    required String id,
    required String name,
    String? description,
  }) async {
    await _client.from('sections').update({
      'name': name,
      'description': description,
      'updated_at': DateTime.now().toIso8601String(),
    }).eq('id', id);
  }

  @override
  Future<void> setSectionStatus({
    required String id,
    required String status,
  }) async {
    await _client.from('sections').update({
      'status': status,
      'updated_at': DateTime.now().toIso8601String(),
    }).eq('id', id);
  }
}