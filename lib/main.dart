/// App entrypoint. Initializes Supabase ONLY when credentials were supplied via
/// `--dart-define`; otherwise the app boots in offline/mock mode so it always
/// runs (no blank screen) for local dev and demos.
///
/// With a backend:
///   flutter run --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...
library;

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';
import 'core/error/error_boundary.dart';
import 'core/persistence/hive_boxes.dart';

void main() {
  // Everything runs inside a guarded zone so an async error escaping a Future
  // is logged rather than tearing the app down. Not awaited on purpose: the
  // zone body owns the app's whole lifetime, so awaiting it here would simply
  // park `main` until the app exits.
  unawaited(
    runZonedGuarded(() async {
      WidgetsFlutterBinding.ensureInitialized();

      // Global error boundary: a widget that throws during build renders a calm
      // fallback panel instead of Flutter's raw red screen. Data-fetch failures
      // still surface through the designed ErrorState in AsyncView.
      //
      // Installed FIRST so it also covers anything thrown while the very first
      // frame is built.
      ErrorWidget.builder = appErrorWidget;

      // Framework errors (build / layout / paint): reported, never fatal.
      FlutterError.onError = FlutterError.presentError;

      // Platform-level async errors that reach the engine.
      PlatformDispatcher.instance.onError = (error, stack) {
        debugPrint('Uncaught platform error: $error\n$stack');
        return true; // handled — do not terminate
      };

      // Local persistence: open Hive boxes before the app reads any repository
      // so offline/mock data survives closing and reopening the app.
      //
      // This used to run unguarded before `runApp`, so a corrupt box, a full
      // disk, or IndexedDB being blocked (web private browsing) threw here and
      // left a permanently blank screen. `initHive` now absorbs its own
      // failures and reports through [storageAvailable]; the stores degrade to
      // memory-only, so broken storage costs durability, never the app.
      await initHive();
      if (!storageAvailable) {
        debugPrint(
          'Local storage unavailable — running in memory-only mode. '
          'Data entered this session will not survive a restart.',
        );
      }

      runApp(const ProviderScope(child: EduManageApp()));
    }, (error, stack) => debugPrint('Uncaught zone error: $error\n$stack')),
  );
}
