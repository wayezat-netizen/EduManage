import 'package:supabase_flutter/supabase_flutter.dart';

import '../../entities/school_class.dart';
import '../class_repository.dart';

class SupabaseClassRepository implements ClassRepository {
  SupabaseClassRepository(this._client);
  final SupabaseClient _client;

  @override
  Future<List<SchoolClass>> getClasses() async {
    final rows = await _client
        .from('classes')
        .select('*, sections!classes_section_id_fkey(name), staff(full_name)')
        .order('name');
    return (rows as List)
        .cast<Map<String, dynamic>>()
        .map(SchoolClass.fromJson)
        .toList();
  }

  @override
  Future<void> addClass({
    required String name,
    required String sectionId,
    String? classType,
    String? teacherId,
    int? totalWeekDays,
    int? capacity,
    String? description,
    String? department,
  }) async {
    await _client.from('classes').insert({
      'name': name,
      'section_id': sectionId,
      'class_type': classType,
      'teacher_id': teacherId,
      'total_week_days': totalWeekDays,
      'capacity': capacity,
      'description': description,
    });
  }

  @override
  Future<void> updateClass({
    required String id,
    required String name,
    required String sectionId,
    String? classType,
    String? teacherId,
    int? totalWeekDays,
    int? capacity,
    String? description,
    String? department,
    String? status,
  }) async {
    await _client
        .from('classes')
        .update({
          'name': name,
          'section_id': sectionId,
          'class_type': classType,
          'teacher_id': teacherId,
          'total_week_days': totalWeekDays,
          'capacity': capacity,
          'description': description,
          'updated_at': DateTime.now().toIso8601String(),
        })
        .eq('id', id);
  }

  @override
  Future<void> deleteClass(String id) async {
    await _client.from('classes').delete().eq('id', id);
  }
}
