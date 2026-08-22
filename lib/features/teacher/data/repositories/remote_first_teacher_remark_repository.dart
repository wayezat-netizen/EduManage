/// Picks the live [SupabaseTeacherRemarkRepository] when `teacher_remarks`
/// answers, and the offline Hive store otherwise — the same rule CMR and the
/// roster use, so a remark never half-lives in two backends.
///
/// Without this the monthly remarks a teacher wrote stayed on that teacher's
/// device: the admin's Teacher Remarks screen and the student's report card
/// both read an empty sheet no matter what had been saved.
library;

import '../../domain/entities/teacher_remark.dart';
import '../../domain/repositories/teacher_remark_repository.dart';
import 'supabase_teacher_remark_repository.dart';

class RemoteFirstTeacherRemarkRepository implements TeacherRemarkRepository {
  RemoteFirstTeacherRemarkRepository(
    this._remote,
    this._offline, {
    this.sessionKey,
  });

  final SupabaseTeacherRemarkRepository _remote;
  final TeacherRemarkRepository _offline;

  /// The current auth user id. Changing it re-runs [_resolve], so a repository
  /// first touched before login is not pinned to the offline store, and a new
  /// session never inherits the previous user's decision.
  final String? Function()? sessionKey;

  Future<TeacherRemarkRepository>? _resolved;
  String? _resolvedFor;

  Future<TeacherRemarkRepository> _source() {
    final key = sessionKey?.call();
    if (_resolved == null || key != _resolvedFor) {
      _resolvedFor = key;
      _resolved = _resolve();
    }
    return _resolved!;
  }

  Future<TeacherRemarkRepository> _resolve() async {
    if ((sessionKey?.call() ?? '').isEmpty) return _offline;
    try {
      await _remote.ensureAvailable();
      return _remote;
    } catch (_) {
      // Table missing, RLS-blocked, or unreachable.
      return _offline;
    }
  }

  /// True once the school database is the active store.
  Future<bool> get isRemote async => identical(await _source(), _remote);

  @override
  Future<List<TeacherRemark>> getRemarksForClass({
    required String classId,
    required String periodName,
  }) async => (await _source()).getRemarksForClass(
    classId: classId,
    periodName: periodName,
  );

  @override
  Future<TeacherRemark?> getRemarkForStudent({
    required String studentId,
    required String periodName,
  }) async => (await _source()).getRemarkForStudent(
    studentId: studentId,
    periodName: periodName,
  );

  @override
  Future<void> saveRemarks(List<TeacherRemark> remarks) async =>
      (await _source()).saveRemarks(remarks);
}
