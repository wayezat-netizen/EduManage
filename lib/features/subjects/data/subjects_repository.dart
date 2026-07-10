import 'package:supabase_flutter/supabase_flutter.dart';

import 'subject_model.dart';

class SubjectsRepository {
  SubjectsRepository(this._client);

  final SupabaseClient _client;

  static const _selectQuery = '''
    id, name, status, class_id, teacher_id, created_at,
    classes ( id, name, section_id, sections ( id, name ) ),
    staff ( id, full_name )
  ''';

  Future<List<SubjectModel>> fetchSubjects({String? searchTerm}) async {
    var query = _client.from('subjects').select(_selectQuery);

    if (searchTerm != null && searchTerm.trim().isNotEmpty) {
      query = query.ilike('name', '%${searchTerm.trim()}%');
    }

    final response = await query.order('created_at', ascending: false);
    return (response as List)
        .map((row) => SubjectModel.fromMap(row as Map<String, dynamic>))
        .toList();
  }

  Future<SubjectModel> fetchSubjectById(String id) async {
    final response = await _client
        .from('subjects')
        .select(_selectQuery)
        .eq('id', id)
        .single();
    return SubjectModel.fromMap(response);
  }

  Future<void> updateSubject({
    required String id,
    required String name,
    String? teacherId,
    required String status,
  }) async {
    await _client.from('subjects').update({
      'name': name,
      'teacher_id': teacherId,
      'status': status,
      'updated_at': DateTime.now().toIso8601String(),
    }).eq('id', id);
  }

  Future<List<Map<String, dynamic>>> fetchTeachers() async {
    final response =
        await _client.from('staff').select('id, full_name').order('full_name');
    return (response as List).cast<Map<String, dynamic>>();
  }

  Future<List<Map<String, dynamic>>> fetchClasses() async {
    final response = await _client
        .from('classes')
        .select('id, name, sections(name)')
        .order('name');
    return (response as List).cast<Map<String, dynamic>>();
  }

  Future<void> insertSubject({
    required String classId,
    required String name,
    String? teacherId,
    required String status,
  }) async {
    await _client.from('subjects').insert({
      'class_id': classId,
      'name': name,
      'teacher_id': teacherId,
      'status': status,
    });
  }
}