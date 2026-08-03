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
import '../../domain/repositories/student_repository.dart';

class RemoteFirstStudentRepository implements StudentRepository {
  RemoteFirstStudentRepository(this._remote, this._offline);

  final StudentRepository _remote;
  final StudentRepository _offline;

  Future<StudentRepository>? _resolved;

  Future<StudentRepository> _source() => _resolved ??= _resolve();

  Future<StudentRepository> _resolve() async {
    try {
      final rows = await _remote.getStudents();
      return rows.isEmpty ? _offline : _remote;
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
  Future<void> setLegacyHistory({
    required String id,
    required String note,
  }) async => (await _source()).setLegacyHistory(id: id, note: note);

  @override
  Future<void> deleteStudent(String id) async =>
      (await _source()).deleteStudent(id);
}
