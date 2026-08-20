// Drives the REAL app + GoRouter to prove the CMR sheet takes over the whole
// window: the shell's sidebar and header must be gone while the grid is open,
// and back must restore them.
//
// This needs the real router because the bug it guards is router-shaped —
// go_router's ShellRoute nests its own Navigator, so a plain
// `Navigator.of(context).push` left the nav bar on screen and the grid squeezed
// into what was left.

import 'package:edumanage/app/app.dart';
import 'package:edumanage/app/router/app_router.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/hive_test_env.dart';

Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 350));
  await tester.pump(const Duration(milliseconds: 350));
}

Future<void> _choose(WidgetTester tester, String label, String value) async {
  final field = find.ancestor(
    of: find.text(label),
    matching: find.byType(DropdownButtonFormField<String?>),
  );
  await tester.ensureVisible(field.first);
  await tester.tap(field.first);
  await tester.pumpAndSettle();
  await tester.tap(find.text(value).last);
  await tester.pumpAndSettle();
}

void main() {
  useHiveTestBoxesOnce();

  testWidgets('the CMR sheet covers the shell, and back restores it', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1500, 1100);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final prevErr = FlutterError.onError;
    FlutterError.onError = (d) {
      if (d.exceptionAsString().toLowerCase().contains('overflow')) return;
      prevErr?.call(d);
    };
    addTearDown(() => FlutterError.onError = prevErr);

    final key = GlobalKey();
    await tester.pumpWidget(
      ProviderScope(child: KeyedSubtree(key: key, child: const EduManageApp())),
    );
    await tester.pumpAndSettle();
    tester.takeException();
    await tester.tap(find.text('Administrator'));
    await tester.pumpAndSettle();
    tester.takeException();
    final creds = find.byType(TextField);
    await tester.enterText(creds.at(0), 'admin@edumanage.pk');
    await tester.enterText(creds.at(1), 'admin123');
    await tester.tap(find.widgetWithText(ElevatedButton, 'Login'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    tester.takeException();

    // The shell is up.
    expect(find.text('Admin Portal'), findsOneWidget);

    final container = ProviderScope.containerOf(key.currentContext!);
    container.read(appRouterProvider).go('/admin/cmr');
    await _settle(tester);
    await _settle(tester);
    tester.takeException();
    // Still inside the shell while the pickers are on screen.
    expect(find.text('Admin Portal'), findsOneWidget);

    await _choose(tester, '1. Class', 'Class 6 (Girls)');
    await _choose(tester, '2. Teacher Name', 'Fakhrun Nisa');
    await _choose(tester, '3. Subject', 'English');
    await _settle(tester);
    await tester.tap(find.text('View Report'));
    await _settle(tester);
    await _settle(tester);
    tester.takeException();

    // The sheet took the whole window: the shell's portal heading and its nav
    // are gone, and the grid is what is on screen.
    expect(find.text('Name Of Student'), findsOneWidget);
    expect(find.text('Admin Portal'), findsNothing);
    expect(find.byTooltip('Back to selection'), findsOneWidget);

    // Back restores the shell with the selection intact.
    await tester.tap(find.byTooltip('Back to selection'));
    await _settle(tester);
    await _settle(tester);
    tester.takeException();
    expect(find.text('Admin Portal'), findsOneWidget);
    expect(find.text('Name Of Student'), findsNothing);
    expect(find.text('View Report'), findsOneWidget);
  });
}
