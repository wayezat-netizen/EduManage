// Guards the profile page's picture controls.
//
// The camera button lives on an avatar that hangs 40px below the banner via
// `Positioned(bottom: -40)`. The enclosing Stack used to be only as tall as the
// banner, so the button painted (thanks to `Clip.none`) but sat entirely
// outside its parent's box — and Flutter does not hit test outside a parent's
// bounds, so the control was completely dead while looking perfectly fine.
// Nothing about that is visible in a screenshot, which is why it needs a test
// that actually taps.

import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:edumanage/core/theme/app_themes.dart';
import 'package:edumanage/features/settings/presentation/pages/my_profile_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../support/hive_test_env.dart';

/// The default banner is a `NetworkImage`, and widget tests have no network —
/// the request fails and the image service reports it as a test exception.
/// Serving a 1x1 transparent PNG for any request keeps the failure noise out of
/// assertions that are about tap targets, not pixels.
class _StubHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) => _StubHttpClient();
}

final _transparentPng = Uint8List.fromList(const [
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D, //
  0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00,
  0x0A, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
  0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00, 0x00, 0x00, 0x00, 0x49,
  0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
]);

class _StubHttpClient implements HttpClient {
  @override
  Future<HttpClientRequest> getUrl(Uri url) async => _StubHttpClientRequest();
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _StubHttpClientRequest implements HttpClientRequest {
  @override
  final HttpHeaders headers = _StubHttpHeaders();
  @override
  Future<HttpClientResponse> close() async => _StubHttpClientResponse();
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _StubHttpClientResponse implements HttpClientResponse {
  @override
  int get statusCode => HttpStatus.ok;
  @override
  int get contentLength => _transparentPng.length;
  @override
  HttpClientResponseCompressionState get compressionState =>
      HttpClientResponseCompressionState.notCompressed;
  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int> event)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) => Stream<List<int>>.value(_transparentPng).listen(
    onData,
    onError: onError,
    onDone: onDone,
    cancelOnError: cancelOnError,
  );
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _StubHttpHeaders implements HttpHeaders {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}


void main() {
  // Repositories under these pages are Hive-backed; open the boxes.
  useHiveTestBoxesOnce();
  setUpAll(() => HttpOverrides.global = _StubHttpOverrides());
  tearDownAll(() => HttpOverrides.global = null);
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<void> pump(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1200, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppThemes.themeFor(AppThemeId.cleanBlue),
          home: const Scaffold(body: MyProfilePage()),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
  }

  testWidgets('the avatar camera button is hit-testable and opens its menu', (
    tester,
  ) async {
    await pump(tester);

    final camera = find.byIcon(Icons.camera_alt_rounded);
    expect(camera, findsOneWidget);

    // `warnIfMissed: false` would mask the very bug this guards, so the tap is
    // left strict: if the button is outside its parent's bounds the hit misses
    // and this fails.
    await tester.tap(camera);
    await tester.pumpAndSettle();

    expect(find.text('View picture'), findsOneWidget);
    expect(find.text('Change picture'), findsOneWidget);
    expect(find.text('Remove picture'), findsOneWidget);
  });

  testWidgets('the banner opens its own view/change/remove menu', (
    tester,
  ) async {
    await pump(tester);

    await tester.tap(find.text('Change Banner'));
    await tester.pumpAndSettle();

    expect(find.text('View banner'), findsOneWidget);
    expect(find.text('Change banner'), findsOneWidget);
    expect(find.text('Remove banner'), findsOneWidget);
  });

  testWidgets('View opens a preview that can be dismissed', (tester) async {
    await pump(tester);

    await tester.tap(find.byIcon(Icons.camera_alt_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.text('View picture'));
    await tester.pumpAndSettle();

    expect(find.byType(InteractiveViewer), findsOneWidget);
    expect(find.text('Default profile picture'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();
    expect(find.byType(InteractiveViewer), findsNothing);
  });

  testWidgets('Remove is disabled while the default artwork is showing', (
    tester,
  ) async {
    await pump(tester);

    await tester.tap(find.byIcon(Icons.camera_alt_rounded));
    await tester.pumpAndSettle();

    // Asserted through behaviour rather than the PopupMenuItem's `enabled`
    // flag: the menu is typed on a private enum, so the test cannot name
    // `PopupMenuItem<_PhotoAction>` to read the widget back. Tapping a disabled
    // item is a no-op, so the confirm dialog must not appear and the menu stays
    // open.
    await tester.tap(find.text('Remove picture'));
    await tester.pumpAndSettle();

    expect(find.text('Remove profile picture?'), findsNothing);
    expect(find.text('Remove picture'), findsOneWidget);
  });
}
