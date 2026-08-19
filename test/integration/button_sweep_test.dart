// Presses every enabled page button for every role and asserts nothing throws.
//
// The nav sweep proves each page *renders*; this proves its controls are wired.
// A handler that throws (a bad cast, a `firstWhere` with no match, a null
// assertion) surfaces to a user as a button that simply does nothing, because
// an exception inside an async `onPressed` becomes an uncaught zone error that
// never reaches the UI. `tester.takeException()` sees both that and build-time
// errors, so this file deliberately does NOT override `FlutterError.onError`.
import 'package:edumanage/app/app.dart';
import 'package:edumanage/app/router/app_router.dart';
import 'package:edumanage/app/router/nav_config.dart';
import 'package:edumanage/core/constants/app_constants.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/hive_test_env.dart';

/// Presses whose effect is to leave the shell entirely.
const _skipLabels = {'Logout', 'Sign out', 'Log out', 'Login'};

/// Shell chrome whose press would end the session or collapse the nav.
const _skipTooltips = {'Sign out', 'Logout', 'Log out', 'Menu'};

/// Layout overflow is checked by the responsive suites, not here.
bool _isOverflow(Object e) => e.toString().toLowerCase().contains('overflow');

void main() {
  useHiveTestBoxesOnce();

  for (final (role, portal, email, pass) in const [
    (AppRole.admin, 'Administrator', 'admin@edumanage.pk', 'admin123'),
    (AppRole.teacher, 'Teacher', 'teacher@edumanage.pk', 'teacher123'),
    (AppRole.student, 'Student', 'student@edumanage.pk', 'student123'),
  ]) {
    testWidgets('${role.value} page buttons never throw', (tester) async {
      tester.view.physicalSize = const Size(1600, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final broken = <String>[];

      /// Empties the binding's pending-exception slot, returning what it held.
      List<String> drain() {
        final out = <String>[];
        while (true) {
          final e = tester.takeException();
          if (e == null) break;
          if (!_isOverflow(e)) out.add(e.toString());
        }
        return out;
      }

      Future<void> settle() async {
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));
        await tester.pump(const Duration(milliseconds: 250));
      }

      final key = GlobalKey();
      await tester.pumpWidget(
        ProviderScope(
          child: KeyedSubtree(key: key, child: const EduManageApp()),
        ),
      );
      await tester.pumpAndSettle();
      drain();
      await tester.tap(find.text(portal));
      await tester.pumpAndSettle();
      drain();
      final creds = find.byType(TextField);
      await tester.enterText(creds.at(0), email);
      await tester.enterText(creds.at(1), pass);
      await tester.tap(find.widgetWithText(ElevatedButton, 'Login'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      drain();

      final container = ProviderScope.containerOf(key.currentContext!);
      final router = container.read(appRouterProvider);
      final base = AppNav.shellBase(role);

      for (final item in AppNav.leavesFor(role)) {
        router.go('$base/${item.path}');
        await settle();
        drain();
        // Page buttons plus toolbar icon actions (Refresh / Export / Print
        // live there). The shell's own chrome is excluded by tooltip so a
        // press cannot end the session mid-sweep.
        Finder buttons() => find.byWidgetPredicate(
          (w) =>
              w is ElevatedButton ||
              w is FilledButton ||
              w is OutlinedButton ||
              (w is IconButton && !_skipTooltips.contains(w.tooltip)),
        );

        final count = buttons().evaluate().length;
        for (var i = 0; i < count; i++) {
          if (i >= buttons().evaluate().length) break;
          final target = buttons().at(i);

          var label = '#$i';
          final texts = find.descendant(of: target, matching: find.byType(Text));
          if (texts.evaluate().isNotEmpty) {
            label = (texts.evaluate().first.widget as Text).data ?? '#$i';
          }
          if (_skipLabels.contains(label)) continue;

          try {
            await tester.tap(target, warnIfMissed: false);
          } catch (_) {
            continue; // detached or off-screen
          }
          await settle();
          for (final e in drain()) {
            broken.add('${item.path} · "$label": $e');
          }

          // Return to the page: a press may have opened a dialog or routed
          // away, and the next press has to start from the same state.
          router.go('$base/${item.path}');
          await settle();
          drain();
        }
      }
      expect(broken, isEmpty, reason: '\n${broken.join('\n')}');
    });
  }
}
