/// Picks the live [SupabaseCmrRepository] when `class_management_reports`
/// answers, and the offline Hive store otherwise — the same rule the roster and
/// the admission queue use, so a CMR never half-lives in two backends.
///
/// The fallback matters: migration 0017 may not be applied to a given project
/// yet, and PostgREST answers that with PGRST205 ("Could not find the table
/// ... in the schema cache"). Without this the whole screen dead-ended on that
/// error and a teacher could not record anything at all.
library;

import '../../domain/entities/cmr_record.dart';
import '../../domain/repositories/cmr_repository.dart';
import 'supabase_cmr_repository.dart';

class RemoteFirstCmrRepository implements CmrRepository {
  RemoteFirstCmrRepository(this._remote, this._offline, {this.sessionKey});

  final SupabaseCmrRepository _remote;
  final CmrRepository _offline;

  /// The current auth user id. Changing it re-runs [_resolve], so a repository
  /// first touched before login does not stay pinned to the offline store — and
  /// signing in as another user never inherits the previous decision.
  final String? Function()? sessionKey;

  Future<CmrRepository>? _resolved;
  String? _resolvedFor;

  Future<CmrRepository> _source() {
    final key = sessionKey?.call();
    if (_resolved == null || key != _resolvedFor) {
      _resolvedFor = key;
      _resolved = _resolve();
    }
    return _resolved!;
  }

  Future<CmrRepository> _resolve() async {
    if ((sessionKey?.call() ?? '').isEmpty) return _offline;
    try {
      await _remote.ensureAvailable();
      return _remote;
    } catch (_) {
      // Table missing (migration not applied), RLS-blocked, or unreachable.
      return _offline;
    }
  }

  /// True once the school database is the active store. The page uses it to
  /// tell the user where their work is being kept.
  Future<bool> get isRemote async => identical(await _source(), _remote);

  @override
  Future<List<CmrRecord>> fetchSheet(CmrSheetKey key) async =>
      (await _source()).fetchSheet(key);

  @override
  Future<void> saveSheet(CmrSheetKey key, List<CmrRecord> records) async =>
      (await _source()).saveSheet(key, records);
}
