// Interaction/flow tests for the Finance screens — these drive the actual
// mutation paths (create / delete / approve) through the dialogs and confirm
// gates, verifying the UI → controller → mock-repo round trip updates the view.
// Smoke tests prove pages render; these prove the write paths work.

import 'package:edumanage/core/theme/app_themes.dart';
import 'package:edumanage/core/widgets/app_button.dart';
import 'package:edumanage/core/widgets/confirm_dialog.dart';
import 'package:edumanage/features/finance/presentation/pages/challan_page.dart';
import 'package:edumanage/features/finance/presentation/pages/class_fee_plan_page.dart';
import 'package:edumanage/features/finance/presentation/pages/new_classes_page.dart';
import 'package:edumanage/features/finance/presentation/pages/scholarships_given_page.dart';
import 'package:edumanage/features/finance/presentation/pages/transport_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> pumpPage(WidgetTester tester, Widget page) async {
    tester.view.physicalSize = const Size(1200, 2200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppThemes.themeFor(AppThemeId.cleanBlue),
          home: Scaffold(body: page),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('Scholarships Given: approving a pending award flips its status',
      (tester) async {
    await pumpPage(tester, const ScholarshipsGivenPage());

    // Two seeded pending awards → two in-table "Approve" text buttons.
    final tableApprove = find.widgetWithText(TextButton, 'Approve');
    expect(tableApprove, findsNWidgets(2));

    // Open the confirm gate for the first, then confirm on the dialog's
    // AppButton (ConfirmDialog uses an AppButton for confirm). The action
    // column is the last of a wide table, so scroll it into view before tapping.
    await tester.ensureVisible(tableApprove.first);
    await tester.pumpAndSettle();
    await tester.tap(tableApprove.first);
    await tester.pumpAndSettle();
    expect(find.byType(ConfirmDialog), findsOneWidget);
    await tester.tap(find.widgetWithText(AppButton, 'Approve'));
    await tester.pumpAndSettle();

    // One pending award remains actionable.
    expect(find.widgetWithText(TextButton, 'Approve'), findsOneWidget);
  });

  testWidgets('Class Fee Plan: deleting a plan removes its row', (tester) async {
    await pumpPage(tester, const ClassFeePlanPage());

    // Two seeded class plans (cls-6a, cls-7b) → two delete icons.
    final deleteIcons = find.byIcon(Icons.delete_outline_rounded);
    expect(deleteIcons, findsNWidgets(2));

    await tester.tap(deleteIcons.first);
    await tester.pumpAndSettle();
    expect(find.byType(ConfirmDialog), findsOneWidget);
    await tester.tap(find.widgetWithText(AppButton, 'Delete'));
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.delete_outline_rounded), findsNWidgets(1));
  });

  testWidgets('Transport: adding a route shows a new route card',
      (tester) async {
    await pumpPage(tester, const TransportPage());

    // Two seeded routes.
    expect(find.text('North Loop'), findsOneWidget);
    expect(find.text('City Center'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Add Route'));
    await tester.pumpAndSettle();

    // Fill the route dialog's five fields in order.
    final fields = find.byType(TextFormField);
    expect(fields, findsNWidgets(5));
    await tester.enterText(fields.at(0), 'East Express');
    await tester.enterText(fields.at(1), 'Van C (LEC-9999)');
    await tester.enterText(fields.at(2), 'Adnan Khan');
    await tester.enterText(fields.at(3), '25');
    await tester.enterText(fields.at(4), '3000');

    await tester.tap(find.widgetWithText(AppButton, 'Add'));
    await tester.pumpAndSettle();

    // New route card appears alongside the seeded ones.
    expect(find.text('East Express'), findsOneWidget);
    expect(find.text('North Loop'), findsOneWidget);
  });

  testWidgets('Challan: Edit dialog updates a challan title', (tester) async {
    await pumpPage(tester, const ChallanPage());

    // Open the first row's Edit action (pencil icon).
    final editIcons = find.byIcon(Icons.edit_outlined);
    expect(editIcons, findsWidgets);
    await tester.ensureVisible(editIcons.first);
    await tester.tap(editIcons.first);
    await tester.pumpAndSettle();

    // Change the title and save.
    final titleField = find.widgetWithText(TextFormField, 'Title');
    expect(titleField, findsOneWidget);
    await tester.enterText(find.byType(TextFormField).first, 'Reissued Tuition');
    await tester.tap(find.widgetWithText(AppButton, 'Save'));
    await tester.pumpAndSettle();

    expect(find.text('Reissued Tuition'), findsOneWidget);
  });

  testWidgets('Challan: per-row Print opens the challan preview',
      (tester) async {
    await pumpPage(tester, const ChallanPage());

    // Row Print buttons carry a 'Print' tooltip; the header bulk button does
    // not — target the tooltip to avoid the header's print icon.
    final printButtons = find.byTooltip('Print');
    expect(printButtons, findsWidgets);
    await tester.ensureVisible(printButtons.first);
    await tester.tap(printButtons.first);
    await tester.pumpAndSettle();

    // The preview slip shows the 3-copy footer.
    expect(
      find.text('School Copy · Bank Copy · Student Copy'),
      findsOneWidget,
    );
  });

  testWidgets(
      'New Classes: creating a plan removes the class from the queue',
      (tester) async {
    await pumpPage(tester, const NewClassesPage());

    // Several classes lack a plan (Grade 8 - A + the Board/Cambridge classes),
    // so the queue has multiple "Create Plan" rows.
    expect(find.text('Grade 8 - A'), findsOneWidget);
    final beforeCount = tester.widgetList(find.text('Create Plan')).length;
    expect(beforeCount, greaterThan(1));

    // Create a plan for the first queued class (blank fee inputs = 0, allowed).
    await tester.ensureVisible(find.text('Create Plan').first);
    await tester.tap(find.text('Create Plan').first);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(AppButton, 'Create'));
    await tester.pumpAndSettle();

    // The derived queue recomputes: it shrank by exactly one row.
    expect(tester.widgetList(find.text('Create Plan')).length, beforeCount - 1);
  });
}
