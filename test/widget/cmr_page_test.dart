// The Class Management Report, end to end across its two screens:
//
//  * [CmrPage] — the four cascading pickers (class → teacher → subject → month).
//  * CmrSheetPage — the grid, pushed as its own screen once the selection is
//    complete, with Back returning to the selection with every choice kept.

import 'package:edumanage/core/theme/app_themes.dart';
import 'package:edumanage/features/attendance/data/repositories/mock/mock_attendance_data.dart'
    as roster;
import 'package:edumanage/features/cmr/data/repositories/mock/hive_cmr_repository.dart';
import 'package:edumanage/features/cmr/domain/entities/cmr_record.dart';
import 'package:edumanage/features/cmr/domain/repositories/cmr_repository.dart';
import 'package:edumanage/features/cmr/presentation/controllers/cmr_providers.dart';
import 'package:edumanage/features/cmr/presentation/pages/cmr_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/hive_test_env.dart';

const _desktop = Size(1500, 1100);

/// Bounded pumps, never `pumpAndSettle`: the loading skeleton shimmers by
/// design, so there is no settled frame to wait for.
Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 350));
  await tester.pump(const Duration(milliseconds: 350));
}

Future<void> _pump(
  WidgetTester tester,
  Size size, {
  CmrRepository? repo,
  List<Override> overrides = const [],
  GlobalKey? scopeKey,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final app = MaterialApp(
    theme: AppThemes.themeFor(AppThemeId.cleanBlue),
    home: const Scaffold(body: CmrPage()),
  );
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        if (repo != null) cmrRepositoryProvider.overrideWithValue(repo),
        ...overrides,
      ],
      child: scopeKey == null ? app : KeyedSubtree(key: scopeKey, child: app),
    ),
  );
  await _settle(tester);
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

// The pickers cascade, so each one is labelled with its step number.
Future<void> _chooseClass(WidgetTester tester, String v) =>
    _choose(tester, '1. Class', v);
Future<void> _chooseTeacher(WidgetTester tester, String v) =>
    _choose(tester, '2. Teacher Name', v);
Future<void> _chooseSubject(WidgetTester tester, String v) =>
    _choose(tester, '3. Subject', v);
Future<void> _chooseMonth(WidgetTester tester, String v) =>
    _choose(tester, '4. Month', v);

/// Completes the cascade; the sheet opens itself on the last pick.
Future<void> _openSheet(
  WidgetTester tester, {
  String className = 'Class 6 (Girls)',
  String teacher = 'Fakhrun Nisa',
  String subject = 'English',
}) async {
  await _chooseClass(tester, className);
  await _chooseTeacher(tester, teacher);
  await _chooseSubject(tester, subject);
  await _settle(tester);
  // Nothing opens by itself — the sheet is behind an explicit View Report.
  await tester.tap(find.text('View Report'));
  await _settle(tester);
  await _settle(tester);
}

Future<void> _back(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Back to selection'));
  await _settle(tester);
  await _settle(tester);
}


/// Cells paint as plain text until tapped, so entering a value is tap-then-type
/// exactly as a user does it. `col` 0–13 are the score cells in header order,
/// 14 is Remarks.
Future<void> _typeCell(
  WidgetTester tester,
  int row,
  int col,
  String value,
) async {
  await tester.tap(find.byKey(ValueKey('cmr-cell-$row-$col')));
  await _settle(tester);
  await tester.enterText(find.byType(TextField), value);
  await tester.pump();
}

/// Commits the open cell by moving off it.
Future<void> _commit(WidgetTester tester) async {
  await tester.testTextInput.receiveAction(TextInputAction.done);
  await _settle(tester);
}

String _previousMonth() {
  final now = DateTime.now();
  return cmrMonthKey(DateTime(now.year, now.month - 1));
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

void main() {
  useHiveTestBoxesOnce();

  // ── The selection screen ────────────────────────────────────────────────

  testWidgets('opens on a prompt, and each step waits for the one before it', (
    tester,
  ) async {
    await _pump(tester, _desktop);
    expect(
      find.text('Choose a class, teacher, subject and month'),
      findsOneWidget,
    );
    // Downstream steps say what they are waiting for rather than sitting empty.
    expect(find.text('Choose a class first'), findsNWidgets(2));

    await _chooseClass(tester, 'Class 6 (Girls)');
    await _settle(tester);
    expect(find.text('Choose a teacher first'), findsOneWidget);
    expect(find.textContaining('Still to choose'), findsOneWidget);

    await _chooseTeacher(tester, 'Fakhrun Nisa');
    await _settle(tester);
    // Still on the selection screen: the subject is the last thing needed.
    expect(find.textContaining('Still to choose'), findsOneWidget);
    expect(find.text('Name Of Student'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('renders on a phone without throwing', (tester) async {
    await _pump(tester, const Size(420, 900));
    expect(tester.takeException(), isNull);
  });

  // ── Opening and leaving the sheet ───────────────────────────────────────

  testWidgets('the sheet opens only when View Report is clicked', (
    tester,
  ) async {
    await _pump(tester, _desktop, repo: _RecordingRepo());
    await _chooseClass(tester, 'Class 6 (Girls)');
    await _chooseTeacher(tester, 'Fakhrun Nisa');
    await _chooseSubject(tester, 'English');
    await _settle(tester);
    // Complete selection, but still on the picker screen.
    expect(find.text('Name Of Student'), findsNothing);
    expect(find.text('View Report'), findsOneWidget);

    await tester.tap(find.text('View Report'));
    await _settle(tester);
    await _settle(tester);

    // The sheet screen, not the selection screen.
    expect(find.text('Name Of Student'), findsOneWidget);
    expect(find.byTooltip('Back to selection'), findsOneWidget);
    expect(find.text('Save Report'), findsOneWidget);
    expect(find.text('New Report'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Back returns to the selection with every choice kept', (
    tester,
  ) async {
    await _pump(tester, _desktop, repo: _RecordingRepo());
    await _openSheet(tester);
    await _back(tester);

    // The selection screen, with the choice summarised and one tap to re-open.
    expect(find.text('Name Of Student'), findsNothing);
    expect(find.text('View Report'), findsOneWidget);
    expect(find.textContaining('Still to choose'), findsNothing);

    // Re-opening does not need the pickers touched again.
    await tester.tap(find.text('View Report'));
    await _settle(tester);
    await _settle(tester);
    expect(find.text('Name Of Student'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('coming back and changing the month opens the new sheet', (
    tester,
  ) async {
    await _pump(tester, _desktop, repo: _RecordingRepo());
    await _openSheet(tester);
    await _back(tester);

    await _chooseMonth(tester, cmrMonthLabel(_previousMonth()));
    await _settle(tester);
    await tester.tap(find.text('View Report'));
    await _settle(tester);
    await _settle(tester);
    expect(find.text('Name Of Student'), findsOneWidget);
    expect(find.textContaining(cmrMonthLabel(_previousMonth())), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('changing the class after Back re-arms the cascade', (
    tester,
  ) async {
    await _pump(tester, _desktop, repo: _RecordingRepo());
    await _openSheet(tester);
    await _back(tester);

    await _chooseClass(tester, 'Class 7 (Girls)');
    await _settle(tester);
    // A new class clears the teacher and subject, so no sheet opens yet.
    expect(find.text('Name Of Student'), findsNothing);
    expect(find.textContaining('Still to choose'), findsOneWidget);

    await _chooseTeacher(tester, 'Fakhrun Nisa');
    await _chooseSubject(tester, 'English');
    await _settle(tester);
    await tester.tap(find.text('View Report'));
    await _settle(tester);
    await _settle(tester);
    expect(find.text('Name Of Student'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  // ── The sheet's layout ──────────────────────────────────────────────────

  testWidgets('the whole sheet fits a laptop viewport without clipping', (
    tester,
  ) async {
    // The regression: the entry block was wider than the card, so Copy / H.W /
    // Responsive / Remarks were cut off the right edge with no scroll cue.
    await _pump(tester, const Size(1366, 900), repo: _RecordingRepo());
    await _openSheet(tester);

    for (final header in const [
      'S.No',
      'Name Of Student',
      'Copy',
      'H.W',
      'Responsive',
      'Remarks',
    ]) {
      expect(find.text(header), findsWidgets, reason: 'missing column $header');
    }

    // The rightmost column is actually inside the viewport, not clipped away.
    final remarks = tester.getRect(find.text('Remarks').first);
    expect(remarks.right, lessThanOrEqualTo(1366));
    expect(tester.takeException(), isNull);
  });

  testWidgets('a narrow viewport scrolls the entry block instead of clipping', (
    tester,
  ) async {
    await _pump(tester, const Size(900, 900), repo: _RecordingRepo());
    await _openSheet(tester);

    // A scrollbar is present, so the hidden columns are discoverable.
    expect(find.byType(Scrollbar), findsWidgets);
    // The name column stays pinned while the entry block scrolls.
    await tester.drag(find.text('Test 1\nT:'), const Offset(-400, 0));
    await tester.pump();
    expect(find.text('Name Of Student'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  // ── Editing, saving and reloading ───────────────────────────────────────

  testWidgets('typing values and saving persists them, then reloads them', (
    tester,
  ) async {
    // An in-memory repository so the write completes on the widget test's fake
    // clock (Hive's file I/O cannot be awaited there). This exercises the
    // sheet's real path: collect → save → invalidate → reload.
    final repo = _RecordingRepo();
    await _pump(tester, _desktop, repo: repo);
    await _openSheet(tester);

    // First student's Test 1 total, then its obtained mark.
    await _typeCell(tester, 0, 0, '20');
    await _typeCell(tester, 0, 1, '15');
    await _commit(tester);

    await tester.tap(find.text('Save Report'));
    await _settle(tester);
    await _settle(tester);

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
    expect(find.text('15'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a saved sheet reopens in edit mode with its values', (
    tester,
  ) async {
    // Seed the store directly, then confirm the sheet opens filled in — the
    // "reloads correctly after saving" half of the workflow. (The save itself
    // is covered on a real clock in test/unit/cmr; Hive writes cannot be
    // awaited under the widget test's fake clock.)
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

    await _pump(tester, _desktop);
    await _openSheet(tester);

    expect(find.text('Saved Report — Editing'), findsOneWidget);
    // The saved values are in the fields, not just in the database.
    expect(find.text('20'), findsWidgets);
    expect(find.text('15'), findsWidgets);
    expect(find.text('No writing paper'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets("a fresh sheet does not inherit the previous one's entries", (
    tester,
  ) async {
    await _pump(tester, _desktop, repo: _RecordingRepo());
    await _openSheet(tester);

    await _typeCell(tester, 0, 0, '20');
    await _commit(tester);
    await _back(tester);

    await _chooseSubject(tester, 'Mathematics');
    await _settle(tester);
    await tester.tap(find.text('View Report'));
    await _settle(tester);
    await _settle(tester);

    // Every score cell on the new sheet is empty.
    expect(find.text('20'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a student admitted while the sheet is open gains a row', (
    tester,
  ) async {
    // Consistency: the roster is the row set, so a mid-session admission must
    // appear without losing anything already typed.
    final extra = <CmrStudent>[];
    final base = roster.seedRosters()['g-class-6'] ?? const [];
    final scopeKey = GlobalKey();

    await _pump(
      tester,
      _desktop,
      repo: _RecordingRepo(),
      scopeKey: scopeKey,
      overrides: [
        cmrClassRosterProvider('g-class-6').overrideWith(
          (ref) async => [
            for (final r in base)
              CmrStudent(id: r.studentId, name: r.studentName, rollNo: r.rollNo),
            ...extra,
          ],
        ),
      ],
    );
    final container = ProviderScope.containerOf(scopeKey.currentContext!);

    await _openSheet(tester);
    await _typeCell(tester, 0, 0, '18');
    await _commit(tester);
    expect(find.text('Nusrat Newcomer'), findsNothing);

    // Admit a student, then let the roster provider re-emit.
    extra.add(
      const CmrStudent(
        id: 'std-new-1',
        name: 'Nusrat Newcomer',
        rollNo: 'G6-99',
      ),
    );
    container.invalidate(cmrClassRosterProvider('g-class-6'));
    await _settle(tester);
    await _settle(tester);

    // The new student has a row, and the value already typed survived.
    expect(find.text('Nusrat Newcomer'), findsOneWidget);
    expect(find.text('18'), findsWidgets);
    expect(tester.takeException(), isNull);
  });


  // ── Frame budget ────────────────────────────────────────────────────────

  testWidgets('a large class builds only the visible rows', (tester) async {
    // The rows must be lazy. Eagerly building a 200-student sheet is
    // 200 x 15 = 3000 text fields per frame, which is what made the grid
    // stutter; a windowed list builds a viewport's worth and no more.
    final big = <CmrStudent>[
      for (var i = 0; i < 200; i++)
        CmrStudent(id: 'big-$i', name: 'Student $i', rollNo: 'R-$i'),
    ];
    await _pump(
      tester,
      _desktop,
      repo: _RecordingRepo(),
      overrides: [
        cmrClassRosterProvider('g-class-6').overrideWith((ref) async => big),
      ],
    );
    await _openSheet(tester);

    // One name per built row, and at most one live text field in the whole
    // sheet. A ~1100px viewport shows about 20 rows, so anything near 200
    // means the list is not windowed.
    final rowsBuilt = find.textContaining('Student ').evaluate().length;
    expect(rowsBuilt, greaterThan(0));
    expect(
      rowsBuilt,
      lessThan(40),
      reason: 'built $rowsBuilt rows — the row list is not lazy',
    );
    // Cells are plain text until one is tapped.
    expect(find.byType(TextField), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('names scroll with their own row — one list, one scrollbar', (
    tester,
  ) async {
    final big = <CmrStudent>[
      for (var i = 0; i < 60; i++)
        CmrStudent(id: 'big-$i', name: 'Student $i', rollNo: 'R-$i'),
    ];
    await _pump(
      tester,
      _desktop,
      repo: _RecordingRepo(),
      overrides: [
        cmrClassRosterProvider('g-class-6').overrideWith((ref) async => big),
      ],
    );
    await _openSheet(tester);

    expect(find.text('Student 0'), findsOneWidget);
    // Scrolling the entry block must carry the names with it — they are
    // separate lists, linked only by the scroll mirror.
    await tester.drag(find.text('Student 3'), const Offset(0, -600));
    await _settle(tester);
    expect(find.text('Student 0'), findsNothing);
    expect(find.textContaining('Student '), findsWidgets);
    expect(tester.takeException(), isNull);
  });


  testWidgets('Tab walks the caret across the row and onto the next', (
    tester,
  ) async {
    final repo = _RecordingRepo();
    await _pump(tester, _desktop, repo: repo);
    await _openSheet(tester);

    await _typeCell(tester, 0, 0, '20');
    // Tab moves to the next cell, taking the single live field with it.
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await _settle(tester);
    expect(find.byType(TextField), findsOneWidget);
    await tester.enterText(find.byType(TextField), '15');
    await _settle(tester);

    // Shift-Tab goes back to where the first value was typed.
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    await _settle(tester);
    expect(find.widgetWithText(TextField, '20'), findsOneWidget);

    // Both landed on the record, in the right columns.
    await _commit(tester);
    await tester.tap(find.text('Save Report'));
    await _settle(tester);
    await _settle(tester);
    final written = repo.saved.last.where((r) => !r.isBlank).single;
    expect(written.tests[0].total, 20);
    expect(written.tests[0].obtained, 15);
    expect(tester.takeException(), isNull);
  });

  // ── Validation ──────────────────────────────────────────────────────────

  testWidgets('an obtained mark above its total is refused, not stored', (
    tester,
  ) async {
    final repo = _RecordingRepo();
    await _pump(tester, _desktop, repo: repo);
    await _openSheet(tester);

    await _typeCell(tester, 0, 0, '20'); // total
    await _typeCell(tester, 0, 1, '25'); // obtained
    await _commit(tester);

    await tester.tap(find.text('Save Report'));
    await _settle(tester);

    expect(find.textContaining('is more than the total'), findsWidgets);
    expect(repo.saved, isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a sheet with nothing entered is refused', (tester) async {
    final repo = _RecordingRepo();
    await _pump(tester, _desktop, repo: repo);
    await _openSheet(tester);

    await tester.tap(find.text('Save Report'));
    await _settle(tester);

    expect(find.textContaining('Enter at least one value'), findsWidgets);
    expect(repo.saved, isEmpty);
    expect(tester.takeException(), isNull);
  });
}
