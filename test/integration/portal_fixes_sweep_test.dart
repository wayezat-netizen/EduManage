// Strict, zero-tolerance sweep over every screen the consolidated portal fix
// pass touched.
//
// The existing nav/button/dropdown sweeps run at 1600x1200 and deliberately
// ignore overflow — layout is their responsive suites' job. This one is the
// opposite: it signs in for real, walks the touched routes at a 400px phone
// AND at desktop, and fails on *any* exception, overflow included. Two of the
// bugs in this pass (the Fee Status row, the timetable toggle) were overflow
// that made a control unreachable, so overflow is a real defect here, not
// cosmetic noise.
//
// It also drives the interactions those screens gained — View Challan, Pay
// Online, Receive Payment, the payment ledger, the remarks pickers — because
// an exception thrown inside an async `onPressed` never reaches the UI and
// looks to a user like a button that simply does nothing.

import 'package:edumanage/app/app.dart';
import 'package:edumanage/app/router/app_router.dart';
import 'package:edumanage/app/router/nav_config.dart';
import 'package:edumanage/core/constants/app_constants.dart';
import 'package:edumanage/core/widgets/widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../support/hive_test_env.dart';

const _phone = Size(400, 900);
const _desktop = Size(1500, 1100);

/// The routes this pass changed, per role.
const _touched = <AppRole, List<String>>{
  AppRole.admin: [
    'challans',
    'fee-verification',
    'teacher-remarks',
    'cmr',
    'messages',
  ],
  AppRole.teacher: ['classes', 'remarks', 'cmr', 'timetable', 'messages'],
  AppRole.student: ['fees', 'timetable', 'contact'],
};

const _logins = <AppRole, (String, String, String)>{
  AppRole.admin: ('Administrator', 'admin@edumanage.pk', 'admin123'),
  AppRole.teacher: ('Teacher', 'teacher@edumanage.pk', 'teacher123'),
  AppRole.student: ('Student', 'student@edumanage.pk', 'student123'),
};

/// Faults this file is deliberately not the judge of, matched on the source
/// they name so that nothing else can hide behind them. Every login has to
/// pass through both of these screens to reach the routes under test.
///
///  * `login_screen.dart` — its card is a fixed 440px tuned for the `Outfit`
///    font, which the test environment does not bundle, so its inner rows
///    measure wide here. `widget_test.dart` already documents and drains this.
///  * `teacher_dashboard_page.dart` — the landing page a teacher login passes
///    through; its phone-width overflow predates this pass.
///  * `NetworkImage` — that dashboard loads a remote hero image and the test
///    runner has no network.
const _preExisting = [
  'login_screen.dart',
  'teacher_dashboard_page.dart',
  'NetworkImage',
];

bool _isPreExisting(String error) =>
    _preExisting.any((needle) => error.contains(needle));

/// Records full [FlutterErrorDetails] so a fault can be attributed to the file
/// that raised it — `takeException` alone yields only the message, and an
/// overflow's message ("A RenderFlex overflowed by 29 pixels…") names no
/// source, so it could not be told apart from a pre-existing one.
///
/// The previous handler is still called: it is the binding's own, and skipping
/// it leaves `_pendingExceptionDetails` null, which trips an assertion the
/// moment an uncaught async error arrives.
class _Recorder {
  final List<String> _seen = [];
  void Function(FlutterErrorDetails)? _previous;

  void install() {
    _previous = FlutterError.onError;
    FlutterError.onError = (details) {
      _seen.add(details.toString());
      _previous?.call(details);
    };
    addTearDown(() => FlutterError.onError = _previous);
  }

  /// Everything since the last drain that this file holds itself to.
  List<String> drain(WidgetTester tester) {
    final captured = [..._seen];
    _seen.clear();
    // Clear the binding's own pending exceptions, and pick up anything that
    // reached it without passing through FlutterError.onError — an uncaught
    // async zone error, which is what a throwing `onPressed` becomes.
    for (var thrown = tester.takeException(); thrown != null;) {
      final text = '$thrown';
      if (!captured.any((e) => e.contains(text))) captured.add(text);
      thrown = tester.takeException();
    }
    return captured.where((e) => !_isPreExisting(e)).toList();
  }
}

Future<GoRouter> _signIn(
  WidgetTester tester,
  AppRole role,
  Size size,
  _Recorder recorder,
) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  final (portal, email, password) = _logins[role]!;
  final key = GlobalKey();
  await tester.pumpWidget(
    ProviderScope(child: KeyedSubtree(key: key, child: const EduManageApp())),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text(portal));
  await tester.pumpAndSettle();
  final creds = find.byType(TextField);
  await tester.enterText(creds.at(0), email);
  await tester.enterText(creds.at(1), password);
  await tester.tap(find.widgetWithText(ElevatedButton, 'Login'));
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
  await tester.pumpAndSettle();
  recorder.drain(tester);

  return ProviderScope.containerOf(key.currentContext!).read(appRouterProvider);
}

/// Bounded pumps — some of these screens shimmer a skeleton that never settles.
Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  for (var i = 0; i < 4; i++) {
    await tester.pump(const Duration(milliseconds: 300));
  }
}

void main() {
  useHiveTestBoxesOnce();

  for (final size in const [_phone, _desktop]) {
    for (final entry in _touched.entries) {
      final role = entry.key;
      testWidgets(
        '${role.value}: touched routes are exception-free @ '
        '${size.width.toInt()}px',
        (tester) async {
          final recorder = _Recorder()..install();
          final router = await _signIn(tester, role, size, recorder);
          final base = AppNav.shellBase(role);

          final broken = <String>[];
          for (final path in entry.value) {
            router.go('$base/$path');
            await _settle(tester);
            for (final error in recorder.drain(tester)) {
              broken.add('$path: $error');
            }
          }
          expect(broken, isEmpty, reason: '\n${broken.join('\n\n')}');
        },
      );
    }
  }

  // ── Interactions the pass added or rewired ───────────────────────────────

  testWidgets('student: View Challan navigates, and the URL follows it', (
    tester,
  ) async {
    final recorder = _Recorder()..install();
    final router = await _signIn(tester, AppRole.student, _phone, recorder);

    router.go('/student/fees');
    await _settle(tester);
    expect(recorder.drain(tester), isEmpty, reason: 'Fee Status render');

    // The seeded student must actually have a challan, or the rest of this
    // test would silently pass by testing nothing.
    expect(find.text('View Challan'), findsWidgets);
    await tester.tap(find.text('View Challan').first);
    await _settle(tester);
    expect(recorder.drain(tester), isEmpty, reason: 'View Challan');
    expect(find.text('Fee Voucher'), findsOneWidget);

    // The location has to change, not just the widget tree: an imperative
    // `push` leaves go_router reporting `/student/fees`, so the address bar
    // never moves and a browser refresh lands back on the list.
    final uri = router.routerDelegate.currentConfiguration.uri;
    expect(uri.path, '/student/fees/challan');
    expect(uri.queryParameters['id'], isNotNull);

    // And there is still a way back without the sidebar.
    expect(find.byTooltip('Back to Fee Status'), findsOneWidget);
    await tester.tap(find.byTooltip('Back to Fee Status'));
    await _settle(tester);
    expect(recorder.drain(tester), isEmpty, reason: 'Back to Fee Status');
    expect(
      router.routerDelegate.currentConfiguration.uri.path,
      '/student/fees',
    );
  });

  testWidgets('student: Pay Online opens a real attach control', (
    tester,
  ) async {
    final recorder = _Recorder()..install();
    final router = await _signIn(tester, AppRole.student, _phone, recorder);

    router.go('/student/fees');
    await _settle(tester);
    recorder.drain(tester);

    expect(find.text('Pay Online'), findsWidgets);
    await tester.tap(find.text('Pay Online').first);
    await _settle(tester);
    expect(recorder.drain(tester), isEmpty, reason: 'Pay Online dialog');
    // Nothing pre-attached, and no path/URL field anywhere.
    expect(find.text('Attach Proof'), findsOneWidget);
    expect(find.text('JPG, JPEG or PNG.'), findsOneWidget);
    expect(find.text('Replace'), findsNothing);
  });

  testWidgets('student: a direct link to an unknown challan never throws', (
    tester,
  ) async {
    final recorder = _Recorder()..install();
    final router = await _signIn(tester, AppRole.student, _desktop, recorder);

    // What a stale bookmark or a hand-edited URL looks like.
    router.go('/student/fees/challan?id=does-not-exist');
    await _settle(tester);
    expect(recorder.drain(tester), isEmpty);
    expect(find.text('Challan not found'), findsOneWidget);

    router.go('/student/fees/challan');
    await _settle(tester);
    expect(recorder.drain(tester), isEmpty);
    expect(find.text('Challan not found'), findsOneWidget);
  });

  testWidgets('admin: Receive Payment and the ledger never throw', (
    tester,
  ) async {
    final recorder = _Recorder()..install();
    final router = await _signIn(tester, AppRole.admin, _desktop, recorder);

    router.go('/admin/challans');
    await _settle(tester);
    expect(recorder.drain(tester), isEmpty, reason: 'Challans render');

    expect(find.text('Receive'), findsWidgets);
    await tester.tap(find.text('Receive').first);
    await _settle(tester);
    expect(recorder.drain(tester), isEmpty, reason: 'Receive Payment');
    expect(find.text('Receive Payment'), findsOneWidget);
    // Part payments, and a proof control that starts empty.
    expect(find.text('Half'), findsOneWidget);
    expect(find.text('Quarter'), findsOneWidget);
    expect(find.text('Attach Proof'), findsOneWidget);

    await tester.tap(find.text('Half'));
    await _settle(tester);
    expect(recorder.drain(tester), isEmpty, reason: 'Half shortcut');

    // Leave via the page's own Cancel: it was pushed onto the shell's
    // Navigator, so `router.go` would leave it sitting on top.
    await tester.tap(find.widgetWithText(AppButton, 'Cancel'));
    await _settle(tester);
    expect(recorder.drain(tester), isEmpty, reason: 'Cancel');
    expect(find.text('Receive Payment'), findsNothing);

    expect(find.byTooltip('Payment history'), findsWidgets);
    await tester.tap(find.byTooltip('Payment history').first);
    await _settle(tester);
    expect(recorder.drain(tester), isEmpty, reason: 'Payment history');
  });

  for (final size in const [_phone, _desktop]) {
    testWidgets(
      'teacher: My Classes exposes no edit path @ ${size.width.toInt()}px',
      (tester) async {
        final recorder = _Recorder()..install();
        final router = await _signIn(tester, AppRole.teacher, size, recorder);
        router.go('/teacher/classes');
        await _settle(tester);
        expect(recorder.drain(tester), isEmpty, reason: 'My Classes');
        expect(find.text('Edit Class'), findsNothing);
      },
    );
  }

  testWidgets('teacher: the remarks pickers never throw', (tester) async {
    final recorder = _Recorder()..install();
    final router = await _signIn(tester, AppRole.teacher, _desktop, recorder);

    router.go('/teacher/remarks');
    await _settle(tester);
    expect(recorder.drain(tester), isEmpty, reason: 'Remarks render');

    // Report period drives a different saved sheet, which retires and rebuilds
    // every field — the path where a disposed controller would surface.
    if (find.text('Term 1').evaluate().isNotEmpty) {
      await tester.tap(find.text('Term 1').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Term 2').last);
      await _settle(tester);
      expect(recorder.drain(tester), isEmpty, reason: 'period change');
    }
  });
}
