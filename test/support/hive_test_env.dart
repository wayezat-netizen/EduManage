/// Opens the app's Hive boxes against a throwaway temp directory, so tests can
/// drive the offline repositories directly.
///
/// The mock repositories are Hive-backed ([JsonBoxStore] calls
/// `Hive.box<String>(name)` in its constructor), which throws "Box not found"
/// unless the boxes are open. Any test that constructs a repository needs this.
library;

import 'dart:io';

import 'package:edumanage/core/persistence/hive_boxes.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// For **widget tests** (`testWidgets`). Opens the boxes once for the whole
/// file and never tears them down.
///
/// `testWidgets` bodies — and their `setUp`/`tearDown` callbacks — run on a fake
/// clock, so awaiting Hive's real file I/O there never returns and the run hangs
/// from the second case onwards. `setUpAll` runs outside that zone, so the open
/// happens exactly once, on the real clock, before any fake time starts.
///
/// Each test file is its own isolate, so nothing leaks between files. Within a
/// file the boxes are shared — fine for render/smoke tests, which read seeded
/// data. A test that asserts exact counts after mutating should use
/// [useHiveTestBoxes] in a plain `test()` instead.
void useHiveTestBoxesOnce() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    // Staff/profile repositories persist through SharedPreferences; without a
    // mock store their `getInstance()` never resolves under test and the pages
    // that read them sit in their loading state forever.
    SharedPreferences.setMockInitialValues({});
    final dir = await Directory.systemTemp.createTemp('edumanage_hive_widget');
    Hive.init(dir.path);
    for (final name in HiveBoxes.all) {
      if (!Hive.isBoxOpen(name)) await Hive.openBox<String>(name);
    }
  });
}

/// For **unit tests** (plain `test()`). Gives every case a clean, isolated set
/// of boxes and deletes them afterwards, so persisted state never leaks between
/// cases. Do not use from `testWidgets` — see [useHiveTestBoxesOnce].
void useHiveTestBoxes() {
  late Directory dir;

  setUp(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    // Drop any box left registered by an earlier case before re-homing Hive:
    // `Hive.init` only changes the home path, so a stale (closed) box of the
    // same name would otherwise still be handed out by `Hive.box(name)`.
    await Hive.close();
    dir = await Directory.systemTemp.createTemp('edumanage_hive_test');
    Hive.init(dir.path);
    for (final name in HiveBoxes.all) {
      await Hive.openBox<String>(name);
    }
  });

  tearDown(() async {
    // Close (which flushes any write still in flight from a repository
    // constructor) BEFORE removing the directory. The order matters both ways:
    // deleting first leaves open boxes pointing at files that no longer exist,
    // and the next `setUp`'s close then blocks on them — which showed up as
    // widget tests hanging from the second case onwards.
    //
    // The short wall-clock flush is safe here because this variant is only for
    // plain `test()` bodies, which run on the real clock. (The widget variant
    // above must never wait: its clock is fake and would never advance.)
    await Future<void>.delayed(const Duration(milliseconds: 60));
    await Hive.close();
    try {
      if (dir.existsSync()) dir.deleteSync(recursive: true);
    } on FileSystemException {
      // A lingering Windows file lock must never fail a test over cleanup.
    }
  });
}
