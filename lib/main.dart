/// App entrypoint. Initializes Supabase ONLY when credentials were supplied via
/// `--dart-define`; otherwise the app boots in offline/mock mode so it always
/// runs (no blank screen) for local dev and demos.
///
/// With a backend:
///   flutter run --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app/app.dart';
import 'core/config/app_config.dart';
import 'core/error/error_boundary.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Global error boundary: a widget that throws during build renders a calm
  // fallback panel instead of Flutter's raw red screen. Data-fetch failures
  // still surface through the designed ErrorState in AsyncView.
  ErrorWidget.builder = appErrorWidget;

  if (AppConfig.isConfigured) {
    await Supabase.initialize(
      url: AppConfig.supabaseUrl,
      publishableKey: AppConfig.supabaseAnonKey,
    );
  }

  runApp(const ProviderScope(child: EduManageApp()));
}