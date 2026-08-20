// The CMR's backend choice. The screen dead-ended on
// "Could not find the table 'public.class_management_reports' in the schema
// cache" (PGRST205) when migration 0017 was not applied to a project — this
// pins the fallback that keeps the teacher working instead.

import 'package:edumanage/features/cmr/data/repositories/remote_first_cmr_repository.dart';
import 'package:edumanage/features/cmr/data/repositories/supabase_cmr_repository.dart';
import 'package:edumanage/features/cmr/domain/entities/cmr_record.dart';
import 'package:edumanage/features/cmr/domain/repositories/cmr_repository.dart';
import 'package:flutter_test/flutter_test.dart';

const _key = CmrSheetKey(
  classId: 'g-class-6',
  month: '2026-08',
  subjectName: 'English',
);

CmrRecord _row(String studentId) => CmrRecord(
  id: 'cmr-$studentId',
  classId: _key.classId,
  className: 'Class 6 (Girls)',
  month: _key.month,
  teacherName: 'Kaleem',
  subjectName: _key.subjectName,
  studentId: studentId,
  studentName: 'Student $studentId',
  tests: const [
    CmrScore(total: 20, obtained: 15),
    CmrScore(),
    CmrScore(),
    CmrScore(),
  ],
);

/// Stands in for the Supabase repository. `available` false reproduces a
/// project without the table.
class _FakeRemote implements SupabaseCmrRepository {
  _FakeRemote({this.available = true});

  bool available;
  int probes = 0;
  final Map<String, List<CmrRecord>> store = {};

  @override
  Future<void> ensureAvailable() async {
    probes++;
    if (!available) {
      throw StateError(
        "Could not find the table 'public.class_management_reports' in the "
        'schema cache',
      );
    }
  }

  @override
  Future<List<CmrRecord>> fetchSheet(CmrSheetKey key) async =>
      store['$key'] ?? const [];

  @override
  Future<void> saveSheet(CmrSheetKey key, List<CmrRecord> records) async =>
      store['$key'] = records;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeOffline implements CmrRepository {
  final Map<String, List<CmrRecord>> store = {};

  @override
  Future<List<CmrRecord>> fetchSheet(CmrSheetKey key) async =>
      store['$key'] ?? const [];

  @override
  Future<void> saveSheet(CmrSheetKey key, List<CmrRecord> records) async =>
      store['$key'] = records;
}

void main() {
  test('a missing table falls back to the offline store, not an error', () async {
    final remote = _FakeRemote(available: false);
    final offline = _FakeOffline();
    final repo = RemoteFirstCmrRepository(
      remote,
      offline,
      sessionKey: () => 'user-1',
    );

    // The read that used to surface PGRST205 now answers with an empty sheet.
    expect(await repo.fetchSheet(_key), isEmpty);
    // And the teacher's work is still kept somewhere.
    await repo.saveSheet(_key, [_row('s1')]);
    expect(offline.store['$_key'], hasLength(1));
    expect(remote.store, isEmpty);
    expect(await repo.isRemote, isFalse);
  });

  test('a live table is used and the probe runs once per session', () async {
    final remote = _FakeRemote();
    final offline = _FakeOffline();
    final repo = RemoteFirstCmrRepository(
      remote,
      offline,
      sessionKey: () => 'user-1',
    );

    await repo.saveSheet(_key, [_row('s1')]);
    await repo.fetchSheet(_key);
    await repo.fetchSheet(_key);

    expect(remote.store['$_key'], hasLength(1));
    expect(offline.store, isEmpty);
    expect(remote.probes, 1);
    expect(await repo.isRemote, isTrue);
  });

  test('signed out stays offline, and signing in re-resolves', () async {
    final remote = _FakeRemote();
    final offline = _FakeOffline();
    String? session;
    final repo = RemoteFirstCmrRepository(
      remote,
      offline,
      sessionKey: () => session,
    );

    // No session: every remote read would be RLS-blocked.
    await repo.saveSheet(_key, [_row('s1')]);
    expect(offline.store['$_key'], hasLength(1));
    expect(await repo.isRemote, isFalse);

    // Signing in must re-decide rather than stay pinned to the offline store.
    session = 'user-1';
    await repo.saveSheet(_key, [_row('s2')]);
    expect(remote.store['$_key'], hasLength(1));
    expect(await repo.isRemote, isTrue);
  });

  test('a session change re-resolves for the new user', () async {
    final remote = _FakeRemote();
    final offline = _FakeOffline();
    var session = 'user-1';
    final repo = RemoteFirstCmrRepository(
      remote,
      offline,
      sessionKey: () => session,
    );

    await repo.fetchSheet(_key);
    expect(remote.probes, 1);

    session = 'user-2';
    await repo.fetchSheet(_key);
    expect(remote.probes, 2);
  });
}
