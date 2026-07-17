import 'package:supabase_flutter/supabase_flutter.dart';

/// Reads Supabase credentials from --dart-define-from-file=env.json
/// (passed at `flutter run` time), and boots the Supabase client.
/// Call `await SupabaseConfig.initialize()` once, before runApp().
class SupabaseConfig {
  static const String supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
  );

  static bool get isConfigured =>
      supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;

  static Future<void> initialize() async {
    await Supabase.initialize(
      url: supabaseUrl,
      publishableKey: supabaseAnonKey,
    );
  }
}

/// Shorthand accessor so you don't have to write
/// Supabase.instance.client everywhere.
final supabase = Supabase.instance.client;
