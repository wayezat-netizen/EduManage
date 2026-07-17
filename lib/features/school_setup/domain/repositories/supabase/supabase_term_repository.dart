import 'package:supabase_flutter/supabase_flutter.dart';

import '../../entities/term.dart';
import '../term_repository.dart';

class SupabaseTermRepository implements TermRepository {
  SupabaseTermRepository(this._client);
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
  Future<List<Term>> getTerms() async {
    final rows = await _client
        .from('terms')
        .select('*, academic_years(name)')
        .order('start_date', ascending: false);
    return (rows as List)
        .cast<Map<String, dynamic>>()
        .map(Term.fromJson)
        .toList();
  }

  @override
  Future<void> addTerm({
    required String name,
    required String academicYearId,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    final schoolId = await _getSchoolId();
    await _client.from('terms').insert({
      'school_id': schoolId,
      'academic_year_id': academicYearId,
      'name': name,
      'start_date': startDate?.toIso8601String(),
      'end_date': endDate?.toIso8601String(),
    });
  }

  @override
  Future<void> updateTerm({
    required String id,
    required String name,
    required String academicYearId,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    await _client
        .from('terms')
        .update({
          'academic_year_id': academicYearId,
          'name': name,
          'start_date': startDate?.toIso8601String(),
          'end_date': endDate?.toIso8601String(),
        })
        .eq('id', id);
  }

  @override
  Future<void> deleteTerm(String id) async {
    await _client.from('terms').delete().eq('id', id);
  }
}
