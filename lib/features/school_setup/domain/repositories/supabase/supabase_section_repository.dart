import 'package:supabase_flutter/supabase_flutter.dart';
import '../../entities/section.dart';
import '../section_repository.dart';

class SupabaseSectionRepository implements SectionRepository {
  SupabaseSectionRepository(this._client);
  final SupabaseClient _client;
  static const _table = 'sections';

  Future<String> _getSchoolId() async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) throw StateError('No authenticated user found.');
    final rows = await _client
        .from('profiles')
        .select('school_id')
        .eq('id', userId)
        .limit(1);
    if (rows.isEmpty) throw StateError('User profile not found.');
    return rows.first['school_id'] as String;
  }

  @override
  Future<List<Section>> getSections() async {
    final rows = await _client.from(_table).select().order('name');
    return (rows as List)
        .map((row) => Section.fromJson(row as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<void> addSection({
    required String name,
    required String description,
    String? vicePrincipalId,
    String? vicePrincipalName,
    String? groupType,
    required DateTime createdAt,
  }) async {
    final schoolId = await _getSchoolId();
    await _client.from(_table).insert({
      'school_id': schoolId,
      'name': name,
      'description': description,
      'status': 'active',
    });
  }

  @override
  Future<void> updateSection({
    required String id,
    required String name,
    required String description,
    required String status,
    String? vicePrincipalId,
    String? vicePrincipalName,
    String? groupType,
    DateTime? createdAt,
  }) async {
    await _client
        .from(_table)
        .update({'name': name, 'description': description, 'status': status})
        .eq('id', id);
  }
}