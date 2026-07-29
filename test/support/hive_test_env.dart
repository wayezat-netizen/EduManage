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

/// Call inside `main()`. Gives every test a clean, isolated set of boxes and
/// deletes them afterwards, so persisted state never leaks between cases.
void useHiveTestBoxes() {
  late Directory dir;

  setUp(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    dir = await Directory.systemTemp.createTemp('edumanage_hive_test');
    Hive.init(dir.path);
    for (final name in HiveBoxes.all) {
      await Hive.openBox<String>(name);
    }
  });

  tearDown(() async {
    await Hive.deleteFromDisk();
    if (dir.existsSync()) {
      dir.deleteSync(recursive: true);
    }
  });
}
