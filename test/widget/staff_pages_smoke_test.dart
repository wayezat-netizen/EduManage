// Smoke tests for the Staff module — every page renders real content at both a
// desktop and a phone width, with no layout overflow.
//
// The staff Add/Edit form gets extra attention here: it carries ~50 fields
// across nine sections and used to live in a 560px modal, so it is the single
// most likely screen in the app to overflow or fail to lay out.

import 'package:edumanage/core/theme/app_themes.dart';
import 'package:edumanage/features/teachers/domain/entities/staff.dart';
import 'package:edumanage/features/teachers/domain/entities/staff_details.dart';
import 'package:edumanage/features/teachers/presentation/pages/staff_detail_page.dart';
import 'package:edumanage/features/teachers/presentation/pages/staff_extra_pages.dart';
import 'package:edumanage/features/teachers/presentation/pages/staff_form_page.dart';
import 'package:edumanage/features/teachers/presentation/pages/staff_list_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/hive_test_env.dart';

void main() {
  // Repositories under these pages are Hive-backed; open the boxes.
  useHiveTestBoxesOnce();
  setUp(() {
    // The mock staff repository persists through SharedPreferences.
    SharedPreferences.setMockInitialValues({});
  });

  Future<void> pump(WidgetTester tester, Widget page, Size size) async {
    tester.view.physicalSize = size;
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

  const desktop = Size(1400, 2600);
  const phone = Size(420, 1600);

  final pages = <String, Widget Function()>{
    'Staff Dashboard': () => const StaffDashboardPage(),
    'Teachers': () => const StaffListPage(view: StaffView.teaching),
    'Staff (Non-Teaching)': () =>
        const StaffListPage(view: StaffView.nonTeaching),
    'Staff Vacated': () => const StaffListPage(view: StaffView.vacated),
    'Transferred (In)': () => const StaffTransfersPage(inbound: true),
    'Transferred (Out)': () => const StaffTransfersPage(inbound: false),
    'Administrator': () => const AdministratorPage(),
    'Add Administrator': () => const AddAdministratorPage(),
    'Add Staff': () => const AddStaffPage(nonTeaching: false),
  };

  for (final entry in pages.entries) {
    testWidgets('${entry.key} renders on desktop', (tester) async {
      await pump(tester, entry.value(), desktop);
      expect(tester.takeException(), isNull);
      expect(find.text(entry.key), findsWidgets);
    });

    testWidgets('${entry.key} renders on a phone without overflow', (
      tester,
    ) async {
      await pump(tester, entry.value(), phone);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Teachers list shows KPIs, the toolbar and seeded staff', (
    tester,
  ) async {
    await pump(tester, const StaffListPage(view: StaffView.teaching), desktop);
    expect(find.text('Teachers'), findsWidgets);
    expect(find.text('Administrators'), findsOneWidget);
    expect(find.byType(TextField), findsWidgets);
    // The seeded roster has at least one teaching post.
    expect(find.textContaining('TEACHER'), findsWidgets);
  });

  testWidgets('Teachers search narrows the table', (tester) async {
    await pump(tester, const StaffListPage(view: StaffView.teaching), desktop);
    await tester.enterText(find.byType(TextField).first, 'zzzzzz');
    await tester.pumpAndSettle();
    expect(find.text('No matching staff'), findsOneWidget);
  });

  testWidgets('Vacated view scopes to staff who have left', (tester) async {
    await pump(tester, const StaffListPage(view: StaffView.vacated), desktop);
    expect(find.text('Vacated'), findsWidgets);
    // No "Add Staff" action on a view of people who already left.
    expect(find.widgetWithText(FilledButton, 'Add Staff'), findsNothing);
  });

  testWidgets('Transferred (In) lists the seeded inbound transfer', (
    tester,
  ) async {
    await pump(tester, const StaffTransfersPage(inbound: true), desktop);
    expect(find.text('Radia Kausar'), findsWidgets);
    // The outbound record belongs to the other view.
    expect(find.text('Imran Shah'), findsNothing);
  });

  testWidgets('Transferred (Out) lists the seeded outbound transfer', (
    tester,
  ) async {
    await pump(tester, const StaffTransfersPage(inbound: false), desktop);
    expect(find.text('Imran Shah'), findsWidgets);
    expect(find.text('Radia Kausar'), findsNothing);
  });

  group('staff form', () {
    testWidgets('renders every section as a full page, not a dialog', (
      tester,
    ) async {
      await pump(tester, const StaffFormView(), desktop);
      expect(tester.takeException(), isNull);
      expect(find.text('Add Staff'), findsWidgets);
      for (final section in [
        'Profile Information',
        'Educational Qualifications',
        'Work Experience',
        'Address',
      ]) {
        expect(find.text(section), findsWidgets, reason: 'missing $section');
      }
      // It must not be inside a modal.
      expect(find.byType(Dialog), findsNothing);
    });

    testWidgets('lays out on a phone without overflow', (tester) async {
      await pump(tester, const StaffFormView(), phone);
      expect(tester.takeException(), isNull);
    });

    testWidgets('validates the required full name before submitting', (
      tester,
    ) async {
      await pump(tester, const StaffFormView(), desktop);
      // Submit lives in the action bar pinned below the scrolling field list,
      // so it is always on screen.
      final submit = find.widgetWithText(FilledButton, 'Add Staff').last;
      await tester.tap(submit);
      await tester.pumpAndSettle();
      expect(find.text('This field is required'), findsWidgets);
    });

    // A live record can carry values this form never wrote — the school
    // database had staff whose privilege column held the role 'teacher', which
    // asserted inside DropdownButton and blanked the whole Edit Staff page.
    testWidgets('edits a record whose stored values are off the option lists', (
      tester,
    ) async {
      await pump(
        tester,
        const StaffFormView(
          existing: Staff(
            id: 's-odd',
            schoolId: 'school-1',
            fullName: 'Odd Record',
            post: 'SOMETHING UNLISTED',
            privilege: 'teacher',
            gender: 'unspecified',
            teacherSubject: 'NOT ON THE LIST',
          ),
        ),
        desktop,
      );
      expect(tester.takeException(), isNull);
      expect(find.text('Edit Staff'), findsWidgets);
      // Not a privilege at all, so it reads as no administrator access.
      expect(find.text('No administrator access'), findsWidgets);
    });

    testWidgets('renders the choice fields from the schema', (tester) async {
      await pump(tester, const StaffFormView(), desktop);
      // Gender is a required pill picker (it replaced a cramped radio row).
      expect(find.text('Gender'), findsOneWidget);
      for (final option in ['Male', 'Female']) {
        expect(find.text(option), findsWidgets, reason: 'missing $option');
      }
      // Privilege is a separate axis from the job title, and is a dropdown.
      expect(find.text('Admin Access'), findsOneWidget);
      expect(find.text('Post (job title)'), findsOneWidget);
    });
  });

  // Every password field in the app is an obscured AppTextField, so this one
  // page covers the reveal button the Change Password dialog also gets.
  testWidgets('password fields mask their input and can reveal it', (
    tester,
  ) async {
    await pump(tester, const AddAdministratorPage(), desktop);

    final masked = find.byWidgetPredicate(
      (w) => w is EditableText && w.obscureText,
    );
    expect(masked, findsNWidgets(2)); // Password + Re-enter Password
    // One reveal button per masked field, and it reveals only its own.
    expect(find.byIcon(Icons.visibility_outlined), findsNWidgets(2));
    await tester.tap(find.byIcon(Icons.visibility_outlined).first);
    await tester.pumpAndSettle();
    expect(masked, findsOneWidget);
    expect(find.byIcon(Icons.visibility_off_outlined), findsOneWidget);
  });

  testWidgets('Add Administrator renders the grant form', (tester) async {
    await pump(tester, const AddAdministratorPage(), desktop);
    expect(find.text('Add Administrator'), findsWidgets);
    expect(find.text('Credentials'), findsOneWidget);
    expect(find.text('Privilege'), findsWidgets);
  });

  testWidgets('Administrator page groups accounts by privilege level', (
    tester,
  ) async {
    await pump(tester, const AdministratorPage(), desktop);
    expect(find.text('Administrator'), findsWidgets);
    // PageSection renders its title as an uppercase eyebrow label.
    expect(find.text('BY PRIVILEGE'), findsOneWidget);
    expect(find.text('Eligible Staff'), findsOneWidget);
  });

  group('staff detail', () {
    final sample = Staff(
      id: 'staff-sample',
      schoolId: 'demo-school',
      fullName: 'Ayesha Siddiqui',
      post: 'TEACHER',
      teacherSubject: 'MATHEMATICS',
      email: 'ayesha@example.edu',
      joiningDate: DateTime(2024, 8, 1),
      presentAddress: const StaffAddress(city: 'Lahore', country: 'Pakistan'),
      qualifications: const [
        Qualification(
          institute: 'Punjab University',
          examPassed: 'MSc Mathematics',
          yearSession: '2019',
        ),
      ],
    );

    testWidgets('renders the record for a staff member', (tester) async {
      await pump(
        tester,
        StaffDetailPage(staffId: sample.id, initial: sample),
        desktop,
      );
      expect(tester.takeException(), isNull);
      expect(find.text('Ayesha Siddiqui'), findsWidgets);
      expect(find.text('Personal Information'), findsOneWidget);
      expect(find.text('Posting'), findsOneWidget);
      expect(find.text('Present Address'), findsOneWidget);
      expect(find.text('MSc Mathematics'), findsWidgets);
    });

    testWidgets('lays out on a phone without overflow', (tester) async {
      await pump(
        tester,
        StaffDetailPage(staffId: sample.id, initial: sample),
        phone,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('shows a not-found state for an unknown id', (tester) async {
      await pump(tester, const StaffDetailPage(staffId: 'nope'), desktop);
      expect(find.text('Staff not found'), findsOneWidget);
    });
  });
}
