import 'package:supabase_flutter/supabase_flutter.dart';

import '../../entities/school_class.dart';
import '../class_repository.dart';

class SupabaseClassRepository implements ClassRepository {
  SupabaseClassRepository(this._client);
  final SupabaseClient _client;

  @override
  Future<List<SchoolClass>> getClasses() async {
    final rows =
        await _client.from('classes').select('*, sections(name)').order('name');
    return (rows as List).cast<Map<String, dynamic>>().map(SchoolClass.fromJson).toList();
  }

  @override
  Future<void> addClass({required String name, required String sectionId}) async {
    await _client.from('classes').insert({'name': name, 'section_id': sectionId});
  }

  @override
  Future<void> updateClass({
    required String id,
    required String name,
    required String sectionId,
  }) async {
    await _client.from('classes').update({
      'name': name,
      'section_id': sectionId,
      'updated_at': DateTime.now().toIso8601String(),
    }).eq('id', id);
  }

  @override
  Future<void> deleteClass(String id) async {
    await _client.from('classes').delete().eq('id', id);
  }
}