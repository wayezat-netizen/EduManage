// The admin dashboard's global search must actually filter the Students page.
//
// It navigates to `/admin/students?q=…`; the page ignored that parameter, so
// pressing Enter landed on the full, unfiltered roster and the search silently
// did nothing.
import 'package:edumanage/app/app.dart';
import 'package:edumanage/app/router/app_router.dart';
import 'package:edumanage/features/students/presentation/pages/students_overview_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/hive_test_env.dart';

void main() {
  useHiveTestBoxesOnce();

  testWidgets('a dashboard search opens Students with the query applied', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1600, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    void drain() {
      while (tester.takeException() != null) {}
    }

    final key = GlobalKey();
    await tester.pumpWidget(
      ProviderScope(child: KeyedSubtree(key: key, child: const EduManageApp())),
    );
    await tester.pumpAndSettle();
    drain();
    await tester.tap(find.text('Administrator'));
    await tester.pumpAndSettle();
    drain();
    final creds = find.byType(TextField);
    await tester.enterText(creds.at(0), 'admin@edumanage.pk');
    await tester.enterText(creds.at(1), 'admin123');
    await tester.tap(find.widgetWithText(ElevatedButton, 'Login'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    drain();

    final container = ProviderScope.containerOf(key.currentContext!);
    final router = container.read(appRouterProvider);

    router.go('/admin/students?q=Ayesha');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    drain();

    // The query reached the page…
    final page = tester.widget<StudentsOverviewPage>(
      find.byType(StudentsOverviewPage),
    );
    expect(page.initialQuery, 'Ayesha');
    // …seeded the search box…
    expect(find.widgetWithText(TextField, 'Ayesha'), findsOneWidget);
    // …and put the page into its filtered state rather than the class picker.
    expect(find.text('Search Results'), findsWidgets);
  });
}
