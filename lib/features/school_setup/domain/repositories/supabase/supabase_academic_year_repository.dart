import 'package:supabase_flutter/supabase_flutter.dart';

import '../../entities/academic_year.dart';
import '../academic_year_repository.dart';

class SupabaseAcademicYearRepository implements AcademicYearRepository {
  SupabaseAcademicYearRepository(this._client);
  final SupabaseClient _client;

  Future<String> _getSchoolId() async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) {
      throw StateError('No logged-in user — cannot resolve school_id.');
    }
    final row = await _client
        .from('profiles')
        .select('school_id')
        .eq('id', userId)
        .single();
    return row['school_id'] as String;
  }

  @override
  Future<List<AcademicYear>> getAcademicYears() async {
    final rows = await _client
        .from('academic_years')
        .select()
        .order('start_date', ascending: false);
    return (rows as List)
        .cast<Map<String, dynamic>>()
        .map(AcademicYear.fromJson)
        .toList();
  }

  @override
  Future<void> addAcademicYear({
    required String name,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    final schoolId = await _getSchoolId();
    await _client.from('academic_years').insert({
      'school_id': schoolId,
      'name': name,
      'start_date': startDate?.toIso8601String(),
      'end_date': endDate?.toIso8601String(),
    });
  }

  @override
  Future<void> updateAcademicYear({
    required String id,
    required String name,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    await _client
        .from('academic_years')
        .update({
          'name': name,
          'start_date': startDate?.toIso8601String(),
          'end_date': endDate?.toIso8601String(),
        })
        .eq('id', id);
  }

  @override
  Future<void> setCurrent(String id) async {
    await _client
        .from('academic_years')
        .update({'is_current': false})
        .neq('id', id);
    await _client
        .from('academic_years')
        .update({'is_current': true})
        .eq('id', id);
  }

  @override
  Future<void> deleteAcademicYear(String id) async {
    await _client.from('academic_years').delete().eq('id', id);
  }
}
