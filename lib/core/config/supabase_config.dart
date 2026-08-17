import 'package:supabase_flutter/supabase_flutter.dart';

import 'app_config.dart';

/// Boots the Supabase client using the credentials in [AppConfig].
/// Call `await SupabaseConfig.initialize()` once, before runApp().
class SupabaseConfig {
  static bool get isConfigured => AppConfig.isConfigured;

  static Future<void> initialize() async {
    await Supabase.initialize(
      url: AppConfig.supabaseUrl,
      publishableKey: AppConfig.supabaseAnonKey,
    );
  }
}

/// Shorthand accessor so you don't have to write
/// Supabase.instance.client everywhere.
///
/// A getter, not a `final`: as a top-level field this was evaluated the first
/// time any library touched it, which threw when [SupabaseConfig.initialize]
/// had not run (tests, offline start-up). Resolving per call lets callers that
/// only reach for it inside a user action keep working once the client is up.
SupabaseClient get supabase => Supabase.instance.client;