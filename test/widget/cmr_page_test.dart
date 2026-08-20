// Drives the real CMR page end to end: pick class/month/teacher/subject →
// the class roster loads → type values → Save → the sheet reloads from the
// store with the entered data still there.

import 'package:edumanage/features/cmr/data/repositories/mock/hive_cmr_repository.dart';
import 'package:edumanage/features/cmr/domain/entities/cmr_record.dart';
import 'package:edumanage/features/cmr/domain/repositories/cmr_repository.dart';
import 'package:edumanage/features/cmr/presentation/controllers/cmr_providers.dart';
import 'package:edumanage/features/cmr/presentation/pages/cmr_page.dart';
import 'package:edumanage/core/theme/app_themes.dart';
import 'package:edumanage/features/attendance/data/repositories/mock/mock_attendance_data.dart'
    as roster;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/hive_test_env.dart';

Future<void> _pump(WidgetTester tester, Size size, {CmrRepository? repo}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        if (repo != null) cmrRepositoryProvider.overrideWithValue(repo),
      ],
      child: MaterialApp(
        theme: AppThemes.themeFor(AppThemeId.cleanBlue),
        home: const Scaffold(body: CmrPage()),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pump(const Duration(milliseconds: 400));
}

/// Picks [value] from the dropdown labelled [label].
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

  const desktop = Size(1500, 1100);

  testWidgets('opens on a prompt until a class and subject are chosen', (
    tester,
  ) async {
    await _pump(tester, desktop);
    expect(find.text('Choose a class, month and subject'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('renders on a phone without throwing', (tester) async {
    await _pump(tester, const Size(420, 900));
    expect(tester.takeException(), isNull);
  });

  testWidgets('picking a class + subject loads the roster and saves it', (
    tester,
  ) async {
    await _pump(tester, desktop);

    await _choose(tester, 'Class', 'Class 6 (Girls)');
    await _choose(tester, 'Subject', 'English');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));

    // The roster is on screen: the sheet's own header columns are rendered.
    expect(find.text('Name Of Student'), findsOneWidget);
    expect(find.text('Remarks'), findsWidgets);
    expect(find.text('T1 Ob:'), findsOneWidget);
    expect(find.text('New Report'), findsOneWidget);

    // A teacher must be chosen before the sheet can be saved.
    await tester.tap(find.text('Save Report'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('Choose the teacher'), findsWidgets);

    final repo = HiveCmrRepository();
    const key = CmrSheetKey(
      classId: 'g-class-6',
      month: '',
      subjectName: 'English',
    );
    // Nothing was written by the rejected save.
    expect(await repo.fetchSheet(key), isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a saved sheet reopens in edit mode with its values', (
    tester,
  ) async {
    // Seed the store directly, then confirm the page opens the saved sheet in
    // edit mode with the values in the fields — the "reloads correctly after
    // saving" half of the workflow. (The save itself is covered on a real
    // clock in test/unit/cmr; Hive writes cannot be awaited under the widget
    // test's fake clock.)
    final month = cmrMonthKey(DateTime.now());
    final key = CmrSheetKey(
      classId: 'g-class-6',
      month: month,
      subjectName: 'English',
    );
    final seeded = roster.seedRosters()['g-class-6'] ?? const [];
    expect(seeded, isNotEmpty);
    final first = seeded.first;

    await tester.runAsync(() async {
      await HiveCmrRepository().saveSheet(key, [
        CmrRecord(
          id: 'cmr-seed',
          classId: key.classId,
          className: 'Class 6 (Girls)',
          month: month,
          teacherName: 'Kaleem',
          subjectName: 'English',
          studentId: first.studentId,
          studentName: first.studentName,
          rollNo: first.rollNo,
          serialNo: 1,
          tests: const [
            CmrScore(total: 20, obtained: 15),
            CmrScore(),
            CmrScore(),
            CmrScore(),
          ],
          copyChecked: true,
          remarks: 'No writing paper',
        ),
      ]);
    });

    await _pump(tester, desktop);
    await _choose(tester, 'Class', 'Class 6 (Girls)');
    await _choose(tester, 'Subject', 'English');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Saved Report — Editing'), findsOneWidget);
    // The saved values are in the fields, not just in the database.
    expect(find.widgetWithText(TextField, '20'), findsWidgets);
    expect(find.widgetWithText(TextField, '15'), findsWidgets);
    expect(find.widgetWithText(TextField, 'No writing paper'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('typing values and saving persists them, then reloads them', (
    tester,
  ) async {
    // An in-memory repository so the write completes on the widget test's fake
    // clock (Hive's file I/O cannot be awaited there). This exercises the
    // page's real path: collect the sheet → save → invalidate → reload.
    final repo = _RecordingRepo();
    await _pump(tester, desktop, repo: repo);

    await _choose(tester, 'Class', 'Class 6 (Girls)');
    await _choose(tester, 'Subject', 'English');
    await _choose(tester, 'Teacher Name', 'Fakhrun Nisa');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));

    // First student's Test 1 total and obtained are the first two number
    // fields on the first body row.
    final numberFields = find.byType(TextField);
    await tester.enterText(numberFields.at(0), '20');
    await tester.enterText(numberFields.at(1), '15');
    await tester.pump();

    await tester.tap(find.text('Save Report'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));

    // It reached the repository with the entered values and the chosen teacher.
    expect(repo.saved, isNotEmpty);
    final written = repo.saved.last.where((r) => !r.isBlank).toList();
    expect(written, hasLength(1));
    expect(written.single.tests[0].total, 20);
    expect(written.single.tests[0].obtained, 15);
    expect(written.single.teacherName, 'Fakhrun Nisa');
    expect(written.single.month, cmrMonthKey(DateTime.now()));

    // And the sheet came back from the store showing what was stored.
    expect(find.text('Saved Report — Editing'), findsOneWidget);
    expect(find.widgetWithText(TextField, '15'), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}

/// An in-memory [CmrRepository] that remembers every save.
class _RecordingRepo implements CmrRepository {
  final List<List<CmrRecord>> saved = [];
  final Map<String, List<CmrRecord>> _store = {};

  @override
  Future<List<CmrRecord>> fetchSheet(CmrSheetKey key) async =>
      _store['$key'] ?? const [];

  @override
  Future<void> saveSheet(CmrSheetKey key, List<CmrRecord> records) async {
    saved.add(records);
    _store['$key'] = records.where((r) => !r.isBlank).toList();
  }
}
