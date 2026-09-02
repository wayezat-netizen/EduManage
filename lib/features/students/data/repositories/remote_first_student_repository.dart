/// Picks the live [SupabaseStudentRepository] when the school database
/// actually answers with a roster, and the offline [MockStudentRepository]
/// otherwise.
///
/// Why this exists: the Supabase project is reachable but its rows are behind
/// RLS, so a session that is not signed in as a real school user reads zero
/// students. Without this the whole app (Finance, Examination, Dashboard,
/// Messaging — everything that reads the shared roster) would go blank the
/// moment the Supabase credentials were configured. The source is resolved once
/// per repository instance and then fixed, so reads and writes never straddle
/// two backends.
library;

import '../../domain/entities/student.dart';
import '../../domain/entities/student_enrollment_import.dart';
import '../../domain/repositories/student_repository.dart';

class RemoteFirstStudentRepository implements StudentRepository {
  RemoteFirstStudentRepository(
    this._remote,
    this._offline, {
    this.isSignedIn,
    this.sessionKey,
  });

  /// Whether a real school user is signed in. A signed-in session is the
  /// authority on which backend to use — see [_resolve].
  final bool Function()? isSignedIn;

  /// Identifies the current session (the auth user id). The resolution is
  /// re-made whenever this changes, so signing in — or switching accounts —
  /// never leaves the app pinned to the backend that the *previous* session
  /// resolved to. Without it a repository built before login stayed on the
  /// offline store for the rest of the run, and every write made after login
  /// was persisted locally while the UI reported success.
  final String? Function()? sessionKey;

  final StudentRepository _remote;
  final StudentRepository _offline;

  Future<StudentRepository>? _resolved;
  String? _resolvedFor;

  Future<StudentRepository> _source() {
    final key = sessionKey?.call();
    if (_resolved == null || key != _resolvedFor) {
      _resolvedFor = key;
      _resolved = _resolve();
    }
    return _resolved!;
  }

  Future<StudentRepository> _resolve() async {
    try {
      final rows = await _remote.getStudents();
      // An EMPTY roster is not a reason to fall back when a school user is
      // signed in: a school whose roster has not been entered yet would
      // otherwise have every admission written to the offline store instead
      // of the database, silently. Only an unreadable database falls back.
      if (rows.isNotEmpty) return _remote;
      return (isSignedIn?.call() ?? false) ? _remote : _offline;
    } catch (_) {
      // Unreachable / unauthenticated / schema drift — fall back rather than
      // leaving every roster-driven screen in an error state.
      return _offline;
    }
  }

  /// True once the live database is the active source. Callers use this to
  /// hide write actions the school database does not accept (Tasks.md §4).
  Future<bool> get isRemote async => identical(await _source(), _remote);

  @override
  Future<List<Student>> getStudents() async => (await _source()).getStudents();

  @override
  Future<void> addStudent(StudentInput input) async =>
      (await _source()).addStudent(input);

  @override
  Future<StudentEnrollmentImportResult> importEnrollment({
    required String campus,
    required List<StudentEnrollmentImportRow> rows,
  }) async =>
      (await _source()).importEnrollment(campus: campus, rows: rows);

  @override
  Future<void> updateStudent({
    required String id,
    required StudentInput input,
    required String status,
  }) async => (await _source()).updateStudent(
    id: id,
    input: input,
    status: status,
  );

  @override
  Future<void> setStatus({
    required String id,
    required String status,
    String? expulsionReason,
    String? freezeReason,
    int? graduationYear,
  }) async => (await _source()).setStatus(
    id: id,
    status: status,
    expulsionReason: expulsionReason,
    freezeReason: freezeReason,
    graduationYear: graduationYear,
  );

  @override
  Future<void> setCredentials({required String id, String? username}) async =>
      (await _source()).setCredentials(id: id, username: username);

  @override
  Future<({int resetCount, int skippedCount, int failedCount})>
  resetStudentPasswords({String? studentId, required String temporaryPassword}) async =>
      (await _source()).resetStudentPasswords(
        studentId: studentId,
        temporaryPassword: temporaryPassword,
      );

  @override
  Future<void> setLegacyHistory({
    required String id,
    required String note,
  }) async => (await _source()).setLegacyHistory(id: id, note: note);

  @override
  Future<void> deleteStudent(String id) async =>
      (await _source()).deleteStudent(id);
}
