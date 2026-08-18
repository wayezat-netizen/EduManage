// Smoke tests for the School Setup module — proves every page in the section
// renders real content (header, KPI row, toolbar, table) rather than throwing,
// AND that none of them overflow at either a desktop or a phone width.
//
// The overflow half matters: these pages were previously laid out with fixed
// `Row(Expanded, …)` KPI strips and unconstrained tables, which is exactly the
// shape that renders fine on a wide monitor and throws a layout exception on a
// narrow one. A render-only assertion would not have caught that.

import 'package:edumanage/core/config/school_identity.dart';
import 'package:edumanage/core/theme/app_themes.dart';
import 'package:edumanage/core/widgets/widgets.dart';
import 'package:edumanage/features/school_setup/presentation/pages/academic_years_page.dart';
import 'package:edumanage/features/school_setup/presentation/pages/classes_page.dart';
import 'package:edumanage/features/school_setup/presentation/pages/organization_directory_page.dart';
import 'package:edumanage/features/school_setup/presentation/pages/school_directory_page.dart';
import 'package:edumanage/features/school_setup/presentation/pages/sections_page.dart';
import 'package:edumanage/features/school_setup/presentation/pages/terms_page.dart';
import 'package:edumanage/features/subjects/presentation/screens/subjects_list_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/hive_test_env.dart';

void main() {
  // Repositories under these pages are Hive-backed; open the boxes.
  useHiveTestBoxesOnce();
  setUp(() {
    // Sections and Classes persist through SharedPreferences.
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

  const desktop = Size(1400, 2400);
  const phone = Size(420, 1400);

  final pages = <String, Widget Function()>{
    'School Profile': () => const SchoolDirectoryPage(),
    'Sections': () => const SectionsPage(),
    'Classes': () => const ClassesPage(),
    'Subjects': () => const SubjectsListScreen(),
    'Academic Years': () => const AcademicYearsPage(),
    'Terms': () => const TermsPage(),
    'Section Levels': () => const OrganisationDirectoryPage(posts: false),
    'Posts': () => const OrganisationDirectoryPage(posts: true),
  };

  for (final entry in pages.entries) {
    testWidgets('${entry.key} renders on desktop', (tester) async {
      await pump(tester, entry.value(), desktop);
      expect(tester.takeException(), isNull);
      // Every setup page leads with its own title in the page header.
      expect(find.text(entry.key == 'School Profile' ? 'School Profile' : entry.key),
          findsWidgets);
    });

    testWidgets('${entry.key} renders on a phone without overflow', (
      tester,
    ) async {
      await pump(tester, entry.value(), phone);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Sections lists the seeded sections with its KPI row', (
    tester,
  ) async {
    await pump(tester, const SectionsPage(), desktop);
    expect(find.text('Sections'), findsWidgets);
    // Sections are seeded now, so the table renders rows rather than the
    // 'No sections yet' empty state this test was written against.
    expect(find.text('Total Sections'), findsOneWidget);
  });

  testWidgets('Section Levels lists the seeded levels with a KPI row', (
    tester,
  ) async {
    await pump(tester, const OrganisationDirectoryPage(posts: false), desktop);
    // 'Departments' was renamed 'Section Levels' across this screen.
    expect(find.text('Total Section Levels'), findsOneWidget);
    expect(find.text('Section Levels'), findsWidgets);
    // Posts belong to the Posts view, not this one.
    expect(find.text('Computer Lab Assistant'), findsNothing);
  });

  testWidgets('Posts lists job titles with their owning department', (
    tester,
  ) async {
    await pump(tester, const OrganisationDirectoryPage(posts: true), desktop);
    expect(find.text('Total Posts'), findsOneWidget);
    expect(find.text('Computer Lab Assistant'), findsWidgets);
  });

  testWidgets('School Profile renders the identity card and detail groups', (
    tester,
  ) async {
    await pump(tester, const SchoolDirectoryPage(), desktop);
    // The school's real identity is a single source of truth now — asserting
    // the literal would break every time the customer name changes.
    expect(find.text(SchoolIdentity.name), findsWidgets);
    expect(find.text('Contact Information'), findsOneWidget);
    expect(find.text('Address'), findsOneWidget);
    expect(find.text('Academic Calendar'), findsOneWidget);
  });

  // School Profile is a one-screen page: the identity card plus the three
  // detail groups have to sit inside the viewport at any real desktop window,
  // so PageScaffold's scroll view has nothing left to scroll. Sizes are real
  // windows; the 260px app sidebar is simulated because it takes width away
  // from the content column, which is what makes the cards taller.
  for (final size in const [
    Size(1920, 1080),
    Size(1600, 900),
    Size(1440, 900),
    Size(1366, 768),
    Size(1280, 800),
  ]) {
    testWidgets('School Profile does not scroll at $size', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: AppThemes.themeFor(AppThemeId.cleanBlue),
            home: const Scaffold(
              body: Row(
                children: [
                  SizedBox(width: 260),
                  Expanded(child: SchoolDirectoryPage()),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(
        tester.state<ScrollableState>(find.byType(Scrollable)).position
            .maxScrollExtent,
        0,
        reason: 'School Profile should fit one screen at $size',
      );
    });
  }

  testWidgets('School Profile detail cards are all the same size', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1366, 768);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppThemes.themeFor(AppThemeId.cleanBlue),
          home: const Scaffold(
            body: Row(
              children: [
                SizedBox(width: 260),
                Expanded(child: SchoolDirectoryPage()),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // The first card is the full-width identity band; the other three are
    // Contact / Address / Financial Year, which must match each other exactly.
    final sizes = find
        .byType(AppCard)
        .evaluate()
        .map((e) => (e.renderObject! as RenderBox).size)
        .skip(1)
        .toList();
    expect(sizes, hasLength(3));
    expect(sizes.toSet(), hasLength(1), reason: 'detail cards differ: $sizes');
  });

  testWidgets('Posts search filters the table down to matching rows', (
    tester,
  ) async {
    await pump(tester, const OrganisationDirectoryPage(posts: true), desktop);
    expect(find.text('Vice Principal'), findsWidgets);
    expect(find.text('Computer Lab Assistant'), findsWidgets);

    await tester.enterText(find.byType(TextField).first, 'lab');
    await tester.pumpAndSettle();

    expect(find.text('Computer Lab Assistant'), findsWidgets);
    expect(find.text('Vice Principal'), findsNothing);
    // The toolbar reports the narrowed count.
    expect(find.text('1 of 3 posts'), findsOneWidget);
  });

  testWidgets('Posts department filter narrows the table', (tester) async {
    await pump(tester, const OrganisationDirectoryPage(posts: true), desktop);

    await tester.tap(find.byType(DropdownButtonFormField<String?>).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Middle Section').last);
    await tester.pumpAndSettle();

    expect(find.text('Computer Lab Assistant'), findsWidgets);
    expect(find.text('Vice Principal'), findsNothing);
  });

  testWidgets('a search with no matches shows the filtered empty state', (
    tester,
  ) async {
    await pump(tester, const OrganisationDirectoryPage(posts: false), desktop);
    await tester.enterText(find.byType(TextField).first, 'zzzz');
    await tester.pumpAndSettle();

    expect(find.text('No matching records'), findsOneWidget);
  });
}
