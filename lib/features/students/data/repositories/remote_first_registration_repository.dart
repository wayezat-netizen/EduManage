/// Picks the live [SupabaseRegistrationRepository] when the `registrations`
/// table answers, and the offline Hive queue otherwise — the same rule the
/// roster uses, so the admission queue never half-lives in two backends.
///
/// The fallback exists because migration 0016 may not be applied yet; once it
/// is, a signed-in school user always reads and writes the database (an empty
/// queue is a real answer, not a reason to fall back).
library;

import '../../domain/entities/registration.dart';
import '../../domain/repositories/registration_repository.dart';
import '../../domain/repositories/student_repository.dart';

class RemoteFirstRegistrationRepository implements RegistrationRepository {
  RemoteFirstRegistrationRepository(
    this._remote,
    this._offline, {
    this.isSignedIn,
    this.sessionKey,
  });

  final RegistrationRepository _remote;
  final RegistrationRepository _offline;
  final bool Function()? isSignedIn;

  /// The current auth user id. Changing it re-runs [_resolve], so a repository
  /// first touched before login does not stay pinned to the offline queue for
  /// the rest of the session.
  final String? Function()? sessionKey;

  Future<RegistrationRepository>? _resolved;
  String? _resolvedFor;

  Future<RegistrationRepository> _source() {
    final key = sessionKey?.call();
    if (_resolved == null || key != _resolvedFor) {
      _resolvedFor = key;
      _resolved = _resolve();
    }
    return _resolved!;
  }

  Future<RegistrationRepository> _resolve() async {
    if (!(isSignedIn?.call() ?? false)) return _offline;
    try {
      await _remote.fetchRegistrations();
      return _remote;
    } catch (_) {
      // Table missing (migration not applied) or unreadable.
      return _offline;
    }
  }

  @override
  Future<List<Registration>> fetchRegistrations() async =>
      (await _source()).fetchRegistrations();

  @override
  Future<void> submitRegistration(RegistrationInput input) async =>
      (await _source()).submitRegistration(input);

  @override
  Future<void> approve(String id, StudentRepository students) async =>
      (await _source()).approve(id, students);

  @override
  Future<void> reject(String id, {String? reason}) async =>
      (await _source()).reject(id, reason: reason);

  @override
  Future<void> reconsider(String id) async => (await _source()).reconsider(id);

  @override
  Future<void> reopen(String id) async => (await _source()).reopen(id);
}
