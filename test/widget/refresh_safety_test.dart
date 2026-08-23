// Screens reached by a direct link or a hard refresh must rebuild themselves
// from the repositories, not from state a previous screen handed over in
// `extra`. Both cases below used to fall back to something wrong rather than
// re-fetching: a blank edit form whose Save wiped the record, and a timetable
// pinned to whatever class the provider happened to default to.

import 'package:edumanage/core/theme/app_themes.dart';
import 'package:edumanage/features/school_setup/domain/entities/section.dart';
import 'package:edumanage/features/school_setup/presentation/controllers/section_providers.dart';
import 'package:edumanage/features/school_setup/presentation/pages/add_edit_section_page.dart';
import 'package:edumanage/features/student/presentation/controllers/student_providers.dart';
import 'package:edumanage/features/students/domain/entities/student.dart';
import 'package:edumanage/features/timetable/presentation/controllers/timetable_providers.dart';
import 'package:edumanage/features/timetable/presentation/pages/student_timetable_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/hive_test_env.dart';

final _section = Section(
  id: 'sec-refresh',
  name: 'Senior Section',
  description: 'Classes 9 to 12.',
  groupType: 'Board',
  createdAt: DateTime(2026, 1, 5),
);

Future<void> _pump(
  WidgetTester tester,
  Widget page, {
  List<Override> overrides = const [],
}) async {
  tester.view.physicalSize = const Size(1400, 1100);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    ProviderScope(
      overrides: overrides,
      child: MaterialApp(
        theme: AppThemes.themeFor(AppThemeId.cleanBlue),
        home: Scaffold(body: page),
      ),
    ),
  );
  await tester.pump();
  for (var i = 0; i < 4; i++) {
    await tester.pump(const Duration(milliseconds: 350));
  }
}

void main() {
  useHiveTestBoxesOnce();

  group('Edit Section on a direct link', () {
    testWidgets('fills the form from the repository when nothing was passed',
        (tester) async {
      // `initial` is null on a refresh. The form used to open completely blank,
      // and Save Changes then overwrote the section's name, group, academic
      // lead and description with empty values.
      await _pump(
        tester,
        const AddEditSectionPage(sectionId: 'sec-refresh'),
        overrides: [
          sectionsProvider.overrideWith((ref) async => [_section]),
        ],
      );

      expect(find.text('Edit Section'), findsWidgets);
      expect(find.widgetWithText(TextFormField, 'Senior Section'), findsOneWidget);
      expect(
        find.widgetWithText(TextFormField, 'Classes 9 to 12.'),
        findsOneWidget,
      );
    });

    testWidgets('says so plainly when the id matches no section',
        (tester) async {
      await _pump(
        tester,
        const AddEditSectionPage(sectionId: 'sec-gone'),
        overrides: [
          sectionsProvider.overrideWith((ref) async => [_section]),
        ],
      );
      expect(find.text('Section not found'), findsOneWidget);
    });
  });

  group('Student timetable on a direct link', () {
    testWidgets('points the shared providers at the student own class',
        (tester) async {
      late ProviderContainer container;
      await _pump(
        tester,
        Consumer(
          builder: (context, ref, _) {
            container = ProviderScope.containerOf(context);
            return const StudentTimetableRoute();
          },
        ),
        overrides: [
          currentStudentProvider.overrideWith(
            (ref) async => const Student(
              id: 'std-01',
              fullName: 'Test Student',
              status: 'active',
              classId: 'cls-9a',
              className: '9-A',
            ),
          ),
        ],
      );

      // Applied on resolution, not once before the first frame — which on a
      // refresh saw a null student and left the page on its default class.
      expect(container.read(timetableClassProvider), 'cls-9a');
      expect(container.read(timetableScopeProvider), TimetableScope.byClass);
    });

    testWidgets('a student with no class is told, not shown another class',
        (tester) async {
      await _pump(
        tester,
        const StudentTimetableRoute(),
        overrides: [
          currentStudentProvider.overrideWith(
            (ref) async => const Student(
              id: 'std-02',
              fullName: 'Unplaced',
              status: 'active',
            ),
          ),
        ],
      );
      expect(find.text('No class assigned yet'), findsOneWidget);
    });
  });
}
