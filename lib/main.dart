/// App entrypoint. Initializes Supabase when credentials are configured in
/// AppConfig; otherwise the app boots in offline/mock mode so it always
/// runs (no blank screen) for local dev and demos.
library;

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';
import 'core/config/supabase_config.dart';
import 'core/error/error_boundary.dart';
import 'core/persistence/hive_boxes.dart';

void main() {
  unawaited(
    runZonedGuarded(() async {
      WidgetsFlutterBinding.ensureInitialized();

      ErrorWidget.builder = appErrorWidget;
      FlutterError.onError = FlutterError.presentError;

      PlatformDispatcher.instance.onError = (error, stack) {
        debugPrint('Uncaught platform error: $error\n$stack');
        return true;
      };

      if (SupabaseConfig.isConfigured) {
        try {
          await SupabaseConfig.initialize();
          debugPrint('Supabase initialized.');
        } catch (e, st) {
          debugPrint('Supabase initialization failed: $e\n$st');
        }
      } else {
        debugPrint(
          'Supabase not configured (check lib/core/config/app_config.dart) — '
          'running offline/mock mode.',
        );
      }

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