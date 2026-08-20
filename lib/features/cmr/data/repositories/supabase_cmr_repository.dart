/// Supabase-backed [CmrRepository] — `class_management_reports`
/// (migration 0017).
///
/// Errors are deliberately not swallowed: a save that Postgres rejects must
/// reach the teacher, because the alternative is a "Saved" message over an
/// empty table.
library;

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/entities/cmr_record.dart';
import '../../domain/repositories/cmr_repository.dart';

class SupabaseCmrRepository implements CmrRepository {
  SupabaseCmrRepository(this._client);

  final SupabaseClient _client;

  static const _table = 'class_management_reports';

  /// Cheapest possible probe that the table exists and is readable. Throws the
  /// PostgrestException (PGRST205 when migration 0017 has not been applied) so
  /// the remote-first wrapper can fall back instead of dead-ending the screen.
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

  @override
  Future<List<CmrRecord>> fetchSheet(CmrSheetKey key) async {
    final schoolId = await _schoolId();
    final rows = await _client
        .from(_table)
        .select()
        .eq('school_id', schoolId)
        .eq('class_id', key.classId)
        .eq('month', key.month)
        .eq('subject_name', key.subjectName)
        .order('serial_no');
    return [
      for (final r in rows) CmrRecord.fromJson(Map<String, dynamic>.from(r)),
    ];
  }

  @override
  Future<void> saveSheet(CmrSheetKey key, List<CmrRecord> records) async {
    final schoolId = await _schoolId();
    final keep = records.where((r) => !r.isBlank).toList();

    // Upsert on the sheet's natural key so re-saving a month edits the rows
    // already there. `id` is left to the table's default for new rows: sending
    // the client-side placeholder id would fail the uuid column.
    if (keep.isNotEmpty) {
      final payload = <Map<String, dynamic>>[];
      for (final r in keep) {
        final json = r.toJson()
          ..remove('id')
          ..['school_id'] = schoolId;
        payload.add(json);
      }
      await _client.from(_table).upsert(
        payload,
        onConflict: 'school_id,class_id,month,subject_name,student_id',
      );
    }

    // Rows the teacher cleared must disappear from the database too, otherwise
    // the next load would resurrect values that are no longer on the sheet.
    final keepIds = keep.map((r) => r.studentId).toList();
    var delete = _client
        .from(_table)
        .delete()
        .eq('school_id', schoolId)
        .eq('class_id', key.classId)
        .eq('month', key.month)
        .eq('subject_name', key.subjectName);
    if (keepIds.isNotEmpty) {
      // The List form lets postgrest quote and escape each id itself — a
      // hand-built "(a,b)" string breaks on any id containing a comma or quote.
      delete = delete.not('student_id', 'in', keepIds);
    }
    await delete;
  }
}
