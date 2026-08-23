/// Harness for the tests that run against the REAL school database.
///
/// Everything else in `test/` proves the app's logic against Hive/in-memory
/// stores. This suite proves the other half: that a write one role makes
/// actually lands in Supabase, that the roles who should see it do, that the
/// roles who should not are blocked by RLS + the app's own scoping, and that it
/// is still there for a session opened afterwards.
///
/// **Two things make a live test possible at all here.**
///
/// 1. `TestWidgetsFlutterBinding` installs an [HttpOverrides] that answers every
///    request with status 400 and never touches the network. Supabase then
///    fails with an opaque `AuthUnknownException`, which is why
///    `test/unit/check_db_test.dart` — which wraps every call in `catch (_)` —
///    has always passed without reading a single row. Clearing
///    `HttpOverrides.global` after the binding is up restores real sockets.
/// 2. Plain `test()` bodies only. `testWidgets` runs on a fake clock, so real
///    socket I/O never completes and the run hangs.
///
/// Credentials live in `test/live/credentials.json`, which is gitignored — see
/// `credentials.example.json`. When it is missing (CI, a fresh clone) the suite
/// **skips itself** with a message instead of failing, so the offline suite
/// stays the thing that gates a commit.
library;

import 'dart:convert';
import 'dart:io';

import 'package:edumanage/core/config/app_config.dart';
import 'package:edumanage/core/persistence/hive_boxes.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// One portal login.
class LiveLogin {
  const LiveLogin(this.email, this.password);
  final String email;
  final String password;
}

/// The three portal logins the scenarios are run through.
class LiveCredentials {
  const LiveCredentials({
    required this.admin,
    required this.teacher,
    required this.student,
  });

  final LiveLogin admin;
  final LiveLogin teacher;
  final LiveLogin student;

  static LiveLogin _login(Map<String, dynamic> json, String key) {
    final row = json[key];
    if (row is! Map) throw StateError('credentials.json has no "$key" entry');
    return LiveLogin('${row['email']}', '${row['password']}');
  }

  static LiveCredentials parse(String source) {
    final json = jsonDecode(source) as Map<String, dynamic>;
    return LiveCredentials(
      admin: _login(json, 'admin'),
      teacher: _login(json, 'teacher'),
      student: _login(json, 'student'),
    );
  }
}

/// `test/live/credentials.json`, resolved relative to the package root so it
/// works whatever directory the runner is launched from.
File get _credentialsFile => File('test/live/credentials.json');

/// Null when the file is absent — the signal to skip, not to fail.
LiveCredentials? tryLoadCredentials() {
  final file = _credentialsFile;
  if (!file.existsSync()) return null;
  try {
    return LiveCredentials.parse(file.readAsStringSync());
  } on Object {
    return null;
  }
}

/// Why the live suite is not running, or null when it is good to go. Returned
/// as `skip:` so the reason is printed next to the skipped group.
String? get liveSkipReason {
  if (tryLoadCredentials() == null) {
    return 'test/live/credentials.json is absent — copy credentials.example.json '
        'and fill in real logins to run the live-database suite.';
  }
  return null;
}

bool _initialized = false;

/// Boots Supabase once per test isolate, against the project the APP reads
/// ([AppConfig]) — deliberately not the stale `env.json` at the repo root,
/// which points at a different project and is unused.
Future<SupabaseClient> initLiveSupabase() async {
  if (!_initialized) {
    TestWidgetsFlutterBinding.ensureInitialized();
    // See the library doc: without this every request is stubbed to a 400.
    HttpOverrides.global = null;
    SharedPreferences.setMockInitialValues({});
    await Supabase.initialize(
      url: AppConfig.supabaseUrl,
      publishableKey: AppConfig.supabaseAnonKey,
    );
    _initialized = true;
  }
  return Supabase.instance.client;
}

/// Opens the app's Hive boxes against a throwaway directory.
///
/// The live providers still reach for offline stores on their fallback paths
/// (and `auth_controller.dart` pulls in the Hive-backed roster), so the boxes
/// have to exist even when every read is answered remotely.
Future<Directory> initLiveHive() async {
  final dir = await Directory.systemTemp.createTemp('edumanage_live');
  Hive.init(dir.path);
  for (final name in HiveBoxes.all) {
    if (!Hive.isBoxOpen(name)) await Hive.openBox<String>(name);
  }
  return dir;
}

/// Signs a client in as [login], retrying through Supabase's auth rate limit.
///
/// GoTrue caps password grants per IP per hour and answers 429
/// `over_request_rate_limit` past it. That is a property of the test harness,
/// not of the app, so it is waited out rather than reported as a failure —
/// but see [LivePortals], which is what keeps the count down to one sign-in
/// per role for a whole run.
Future<User> signInAs(SupabaseClient client, LiveLogin login) async {
  for (var attempt = 0; ; attempt++) {
    try {
      final res = await client.auth.signInWithPassword(
        email: login.email,
        password: login.password,
      );
      final user = res.user;
      if (user == null) {
        throw StateError('Live sign-in failed for ${login.email}');
      }
      return user;
    } on AuthApiException catch (e) {
      if (e.statusCode != '429' || attempt >= 3) rethrow;
      await Future<void>.delayed(Duration(seconds: 20 * (attempt + 1)));
    }
  }
}

/// One signed-in client per role, held open for the whole run.
///
/// The first version of this suite drove a single client and re-authenticated
/// on every role switch — roughly twenty-five password grants per run, which
/// tripped GoTrue's hourly rate limit part-way through and failed tests that
/// had nothing wrong with them. Three independent clients is both kinder to
/// the limit and a truer model of what is being tested: three portals open at
/// once, each with its own session, reading the same database.
class LivePortals {
  LivePortals._(this.admin, this.teacher, this.student);

  final SupabaseClient admin;
  final SupabaseClient teacher;
  final SupabaseClient student;

  static Future<SupabaseClient> _open(LiveLogin login) async {
    final client = SupabaseClient(
      AppConfig.supabaseUrl,
      AppConfig.supabaseAnonKey,
    );
    await signInAs(client, login);
    return client;
  }

  static Future<LivePortals> open(LiveCredentials creds) async {
    // Sequential on purpose: three simultaneous password grants read to GoTrue
    // exactly like the burst that trips the limit.
    final admin = await _open(creds.admin);
    final teacher = await _open(creds.teacher);
    final student = await _open(creds.student);
    return LivePortals._(admin, teacher, student);
  }

  Future<void> close() async {
    for (final client in [admin, teacher, student]) {
      try {
        await client.dispose();
      } on Object {
        // Never fail a run over teardown of a socket we are done with.
      }
    }
  }
}

/// Marks every record this suite creates, so a row left behind by a crashed run
/// is identifiable — and removable — at a glance.
const liveTestTag = '[AUTOTEST]';

/// A unique suffix per run, so two runs never collide on
/// `unique(student_id, period_name)` or read each other's leftovers.
String liveTestStamp() =>
    DateTime.now().toUtc().toIso8601String().replaceAll(RegExp(r'[^0-9]'), '');

/// Deletes rows this suite created, as the role that may delete them.
///
/// Registered with `addTearDown` at the moment of the write, so cleanup runs
/// even when the assertion in between fails — a failing test must not be the
/// reason test data is left in the school's database.
class LiveCleanup {
  LiveCleanup(this._client);

  final SupabaseClient _client;
  final _pending = <Future<void> Function()>[];

  /// Queues a hard delete of `table` where `column` equals [value].
  void deleteWhere(String table, String column, String value) {
    _pending.add(() async {
      await _client.from(table).delete().eq(column, value);
    });
  }

  /// Queues a hard delete of `table` for a set of ids.
  void deleteIds(String table, Iterable<String> ids) {
    final list = ids.toList();
    if (list.isEmpty) return;
    _pending.add(() async {
      await _client.from(table).delete().inFilter('id', list);
    });
  }

  /// Runs every queued delete. Failures are collected, not thrown one at a
  /// time, so one stubborn row cannot strand the rest.
  Future<void> run() async {
    final failures = <String>[];
    for (final job in _pending.reversed) {
      try {
        await job();
      } on Object catch (e) {
        failures.add('$e');
      }
    }
    _pending.clear();
    if (failures.isNotEmpty) {
      fail('Live test data could not be cleaned up: ${failures.join('; ')}');
    }
  }
}
