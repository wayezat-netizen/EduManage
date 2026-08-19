// Changes every dropdown on every page and asserts nothing throws.
//
// Most list/report screens load nothing until a class, term or curriculum is
// picked, so the nav and button sweeps only ever exercise their empty state.
// This drives the selection itself — the path where a screen actually maps
// roster rows, computes a report, or queries a filtered provider.
import 'package:edumanage/app/app.dart';
import 'package:edumanage/app/router/app_router.dart';
import 'package:edumanage/app/router/nav_config.dart';
import 'package:edumanage/core/constants/app_constants.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/hive_test_env.dart';

bool _isOverflow(Object e) => e.toString().toLowerCase().contains('overflow');

void main() {
  useHiveTestBoxesOnce();

  for (final (role, portal, email, pass) in const [
    (AppRole.admin, 'Administrator', 'admin@edumanage.pk', 'admin123'),
    (AppRole.teacher, 'Teacher', 'teacher@edumanage.pk', 'teacher123'),
    (AppRole.student, 'Student', 'student@edumanage.pk', 'student123'),
  ]) {
    testWidgets('${role.value} dropdown selections never throw', (tester) async {
      tester.view.physicalSize = const Size(1600, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final broken = <String>[];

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

        final dropdownCount = find.byType(DropdownButton<String>).evaluate().length +
            find.byType(DropdownButtonFormField<String>).evaluate().length;

        for (var d = 0; d < dropdownCount; d++) {
          router.go('$base/${item.path}');
          await settle();
          drain();

          final all = find.byWidgetPredicate(
            (w) => w is DropdownButton<String> || w is DropdownButtonFormField<String>,
          );
          if (d >= all.evaluate().length) break;
          try {
            await tester.tap(all.at(d), warnIfMissed: false);
          } catch (_) {
            continue;
          }
          await settle();
          for (final e in drain()) {
            broken.add('${item.path} · dropdown $d open: $e');
          }

          // Pick the last item in the opened menu — the overlay holds one
          // entry per option plus the button's own copy of the current value.
          final items = find.byType(DropdownMenuItem<String>, skipOffstage: false);
          final n = items.evaluate().length;
          if (n == 0) continue;
          try {
            await tester.tap(items.at(n - 1), warnIfMissed: false);
          } catch (_) {
            continue;
          }
          await settle();
          for (final e in drain()) {
            broken.add('${item.path} · dropdown $d select: $e');
          }
        }
      }
      expect(broken, isEmpty, reason: '\n${broken.join('\n')}');
    });
  }
}
