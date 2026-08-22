/// Supabase-backed [TermRepository] — the `terms` table.
///
/// Terms are school-wide reference data: the admin defines them here, and Marks
/// Entry, the performance sheets and the report periods all read them. Keeping
/// them in a per-session in-memory list meant an admin's term vanished on
/// restart and no other portal ever saw it.
///
/// Live columns (probed, not assumed): id, school_id, name, start_date,
/// end_date, created_at. There is no `academic_year_id` and no `deleted_at`, and
/// `id` is a `text` primary key with no default — so an id is generated here.
/// `unique (school_id, name)` is what stops the same term being defined twice.
library;

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/entities/term.dart';
import '../../domain/repositories/term_repository.dart';

class SupabaseTermRepository implements TermRepository {
  SupabaseTermRepository(this._client);

  final SupabaseClient _client;

  static const _table = 'terms';

  /// Cheapest probe that the table exists and is readable, so the remote-first
  /// wrapper can fall back instead of dead-ending the screen.
  Future<void> ensureAvailable() async {
    await _client.from(_table).select('id').limit(1);
  }

  Future<String> _schoolId() async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) throw StateError('Please sign in again.');
    final rows = await _client
        .from('profiles')
        .select('school_id')
        .eq('id', userId)
        .limit(1);
    if (rows.isEmpty) throw StateError('Your profile has no school.');
    return rows.first['school_id'] as String;
  }

  Term _toEntity(Map<String, dynamic> row) => Term(
    id: '${row['id']}',
    schoolId: '${row['school_id']}',
    // The live table carries no academic-year link. The entity keeps the field
    // for the offline store, so it is reported as empty rather than invented.
    academicYearId: '',
    name: (row['name'] as String?) ?? '',
    startDate: row['start_date'] == null
        ? null
        : DateTime.tryParse('${row['start_date']}'),
    endDate: row['end_date'] == null
        ? null
        : DateTime.tryParse('${row['end_date']}'),
    createdAt:
        DateTime.tryParse('${row['created_at']}') ?? DateTime.now(),
  );

  static String? _date(DateTime? d) => d?.toIso8601String().split('T').first;

  @override
  Future<List<Term>> getTerms() async {
    final schoolId = await _schoolId();
    final rows = await _client
        .from(_table)
        .select('id, school_id, name, start_date, end_date, created_at')
        .eq('school_id', schoolId)
        .order('start_date');
    return [for (final r in rows) _toEntity(Map<String, dynamic>.from(r))];
  }

  @override
  Future<void> addTerm({
    required String name,
    required String academicYearId,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    final schoolId = await _schoolId();
    await _client.from(_table).insert({
      // `id` is `text` with no default — Postgres will not fill it in.
      'id': 'term-${DateTime.now().microsecondsSinceEpoch}',
      'school_id': schoolId,
      'name': name,
      'start_date': _date(startDate),
      'end_date': _date(endDate),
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
    final schoolId = await _schoolId();
    await _client
        .from(_table)
        .update({
          'name': name,
          'start_date': _date(startDate),
          'end_date': _date(endDate),
        })
        .eq('id', id)
        .eq('school_id', schoolId);
  }

  @override
  Future<void> deleteTerm(String id) async {
    final schoolId = await _schoolId();
    // No `deleted_at` column on the live table, so this is a hard delete.
    await _client.from(_table).delete().eq('id', id).eq('school_id', schoolId);
  }
}
