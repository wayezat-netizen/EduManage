// Smoke tests for the newly-built admin sections (Staff, Administrator, Notice
// Board, SMS, Settings, Attendance) — each renders real data/forms, no
// placeholder fallthrough, no runtime wiring errors.

import 'package:edumanage/core/theme/app_themes.dart';
import 'package:edumanage/core/widgets/app_button.dart';
import 'package:edumanage/features/attendance/presentation/pages/attendance_admin_pages.dart';
import 'package:edumanage/features/messaging/domain/entities/sms_message.dart';
import 'package:edumanage/features/messaging/presentation/pages/sms_pages.dart';
import 'package:edumanage/features/notices/presentation/pages/notice_admin_pages.dart';
import 'package:edumanage/features/settings/presentation/pages/settings_page.dart';
import 'package:edumanage/features/teachers/presentation/pages/staff_extra_pages.dart';
import 'package:edumanage/features/teachers/presentation/pages/staff_list_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/hive_test_env.dart';

void main() {
  // Repositories under these pages are Hive-backed; open the boxes.
  useHiveTestBoxesOnce();
  Future<void> pump(WidgetTester tester, Widget page) async {
    tester.view.physicalSize = const Size(1300, 2200);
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

  testWidgets('Staff dashboard shows headcount KPIs', (tester) async {
    await pump(tester, const StaffDashboardPage());
    expect(find.text('Total Staff'), findsOneWidget);
    expect(find.text('Teaching'), findsOneWidget);
  });

  testWidgets('Non-teaching staff view renders', (tester) async {
    await pump(tester, const StaffListPage(view: StaffView.nonTeaching));
    // The heading and the breadcrumb both carry the view's name.
    expect(find.text('Staff (Non-Teaching)'), findsWidgets);
  });

  testWidgets('Administrator page renders admins', (tester) async {
    await pump(tester, const AdministratorPage());
    expect(find.text('Administrator'), findsWidgets);
  });

  testWidgets('Staff Transferred (In) shows the seeded transfer', (tester) async {
    await pump(tester, const StaffTransfersPage(inbound: true));
    expect(find.text('Radia Kausar'), findsOneWidget);
    expect(find.text('New Incoming'), findsOneWidget);
  });

  testWidgets('Notice page lists seeded notices', (tester) async {
    await pump(tester, const NoticePage());
    expect(find.text('Parent-Teacher Meeting'), findsOneWidget);
  });

  testWidgets('Add Notice posts a new notice', (tester) async {
    await pump(tester, const AddNoticePage());
    await tester.enterText(
        find.widgetWithText(TextField, 'Title'), 'Test Notice');
    await tester.enterText(
        find.widgetWithText(TextField, 'Description'), 'Body text here');
    await tester.tap(find.widgetWithText(AppButton, 'Post Notice'));
    await tester.pumpAndSettle();
    // Field clears after a successful post.
    expect(find.text('Test Notice'), findsNothing);
  });

  testWidgets('Send SMS to Student exposes categories', (tester) async {
    await pump(
      tester,
      const SendSmsPage(recipientGroup: SmsRecipient.student),
    );
    expect(find.text('Send SMS to Student'), findsWidgets);
    expect(find.text('Message Type (Category)'), findsWidgets);
  });

  testWidgets('View SMS shows the sent log', (tester) async {
    await pump(tester, const ViewSmsPage());
    expect(find.text('View SMS Log'), findsWidgets);
  });

  testWidgets('Settings shows theme choices', (tester) async {
    await pump(tester, const SettingsPage());
    expect(find.text('Theme'), findsOneWidget);
    expect(find.text('Account'), findsOneWidget);
  });

  testWidgets('Holidays page lists seeded holidays', (tester) async {
    await pump(tester, const HolidaysPage());
    expect(find.text('Independence Day'), findsOneWidget);
    expect(find.text('Add Holiday'), findsOneWidget);
  });

  testWidgets('Attendance Reports renders the filter bar', (tester) async {
    await pump(tester, const AttendanceReportsPage());
    expect(find.text('Attendance Reports'), findsOneWidget);
    // The action is disabled until a class/student is picked, but present.
    expect(find.widgetWithText(FilledButton, 'Create Report'), findsOneWidget);
  });
}
