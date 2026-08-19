// Sweeps EVERY nav leaf of EVERY role through the real GoRouter + AppShell and
// asserts each one builds a real page: no thrown exception, and no
// FeaturePlaceholder (which is what an unrouted nav item silently falls back
// to — a menu entry that looks live but does nothing).
import 'package:edumanage/app/app.dart';
import 'package:edumanage/app/router/app_router.dart';
import 'package:edumanage/app/router/nav_config.dart';
import 'package:edumanage/core/constants/app_constants.dart';
import 'package:edumanage/core/widgets/feature_placeholder.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/hive_test_env.dart';

void main() {
  useHiveTestBoxesOnce();

  for (final (role, portal, email, pass) in const [
    (AppRole.admin, 'Administrator', 'admin@edumanage.pk', 'admin123'),
    (AppRole.teacher, 'Teacher', 'teacher@edumanage.pk', 'teacher123'),
    (AppRole.student, 'Student', 'student@edumanage.pk', 'student123'),
  ]) {
    testWidgets('every ${role.value} nav leaf builds a real page', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1600, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final errors = <String>[];
      final prevErr = FlutterError.onError;
      FlutterError.onError = (d) {
        final s = d.exceptionAsString();
        if (s.toLowerCase().contains('overflow')) return;
        errors.add(s);
      };
      addTearDown(() => FlutterError.onError = prevErr);

      final key = GlobalKey();
      await tester.pumpWidget(
        ProviderScope(
          child: KeyedSubtree(key: key, child: const EduManageApp()),
        ),
      );
      await tester.pumpAndSettle();
      tester.takeException();
      await tester.tap(find.text(portal));
      await tester.pumpAndSettle();
      tester.takeException();
      final creds = find.byType(TextField);
      await tester.enterText(creds.at(0), email);
      await tester.enterText(creds.at(1), pass);
      await tester.tap(find.widgetWithText(ElevatedButton, 'Login'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      tester.takeException();

      final container = ProviderScope.containerOf(key.currentContext!);
      final router = container.read(appRouterProvider);
      final base = AppNav.shellBase(role);
      final broken = <String>[];
      for (final item in AppNav.leavesFor(role)) {
        errors.clear();
        router.go('$base/${item.path}');
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pump(const Duration(milliseconds: 300));
        final ex = tester.takeException();
        if (ex != null && !ex.toString().toLowerCase().contains('overflow')) {
          broken.add('${item.path}: THREW $ex');
        }
        if (errors.isNotEmpty) broken.add('${item.path}: ERROR ${errors.first}');
        if (find.byType(FeaturePlaceholder).evaluate().isNotEmpty) {
          broken.add('${item.path}: PLACEHOLDER (${item.label})');
        }
      }
      expect(broken, isEmpty, reason: '\n${broken.join('\n')}');
    });
  }

  // Second pass: exercise the interactive surface of every page — type into
  // each search/filter field and tap each chip/segment — so that a filter or
  // search callback that throws is caught here rather than by a user.
  for (final (role, portal, email, pass) in const [
    (AppRole.admin, 'Administrator', 'admin@edumanage.pk', 'admin123'),
    (AppRole.teacher, 'Teacher', 'teacher@edumanage.pk', 'teacher123'),
    (AppRole.student, 'Student', 'student@edumanage.pk', 'student123'),
  ]) {
    testWidgets('${role.value} search + filter controls never throw', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1600, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final errors = <String>[];
      final prevErr = FlutterError.onError;
      FlutterError.onError = (d) {
        final s = d.exceptionAsString();
        if (s.toLowerCase().contains('overflow')) return;
        errors.add(s);
      };
      addTearDown(() => FlutterError.onError = prevErr);

      final key = GlobalKey();
      await tester.pumpWidget(
        ProviderScope(
          child: KeyedSubtree(key: key, child: const EduManageApp()),
        ),
      );
      await tester.pumpAndSettle();
      tester.takeException();
      await tester.tap(find.text(portal));
      await tester.pumpAndSettle();
      tester.takeException();
      final creds = find.byType(TextField);
      await tester.enterText(creds.at(0), email);
      await tester.enterText(creds.at(1), pass);
      await tester.tap(find.widgetWithText(ElevatedButton, 'Login'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      tester.takeException();

      final container = ProviderScope.containerOf(key.currentContext!);
      final router = container.read(appRouterProvider);
      final base = AppNav.shellBase(role);
      final broken = <String>[];

      Future<void> settle() async {
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));
        await tester.pump(const Duration(milliseconds: 250));
      }

      void record(String path, String what) {
        final ex = tester.takeException();
        if (ex != null && !ex.toString().toLowerCase().contains('overflow')) {
          broken.add('$path [$what]: THREW $ex');
        }
        for (final e in errors) {
          broken.add('$path [$what]: ERROR $e');
        }
        errors.clear();
      }

      for (final item in AppNav.leavesFor(role)) {
        router.go('$base/${item.path}');
        await settle();
        record(item.path, 'open');

        // Type a query into every text field on the page. Two passes: a query
        // that matches nothing (exercises the empty state) and one that is
        // likely to match (exercises the filtered render).
        for (final probe in const ['zzzznomatch', 'a']) {
          final fields = find.byType(TextField).evaluate().length;
          for (var i = 0; i < fields; i++) {
            final f = find.byType(TextField);
            if (i >= f.evaluate().length) break;
            try {
              await tester.enterText(f.at(i), probe);
            } catch (_) {
              continue; // off-screen / not editable
            }
            await settle();
            record(item.path, 'search "$probe" field $i');
          }
        }

        // Tap every filter chip / segment on the page.
        for (final type in <Type>[FilterChip, ChoiceChip]) {
          final n = find.byType(type).evaluate().length;
          for (var i = 0; i < n; i++) {
            final f = find.byType(type);
            if (i >= f.evaluate().length) break;
            try {
              await tester.tap(f.at(i), warnIfMissed: false);
            } catch (_) {
              continue;
            }
            await settle();
            record(item.path, '$type $i');
          }
        }
      }
      expect(broken, isEmpty, reason: '\n${broken.join('\n')}');
    });
  }
}
