/// Environment + flavor configuration.
///
/// Secrets are injected at build time via `--dart-define` and never committed:
///
/// ```
/// flutter run --dart-define=SUPABASE_URL=https://xyz.supabase.co \
///             --dart-define=SUPABASE_ANON_KEY=... \
///             --dart-define=APP_FLAVOR=dev
/// ```
///
/// The service-role key is NEVER present here — it lives only in Edge Functions.
library;

enum AppFlavor { dev, staging, prod }

class AppConfig {
  const AppConfig._();

  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: '',
  );

  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: '',
  );

  static const String _flavorRaw = String.fromEnvironment(
    'APP_FLAVOR',
    defaultValue: 'dev',
  );

  static AppFlavor get flavor => switch (_flavorRaw) {
    'prod' => AppFlavor.prod,
    'staging' => AppFlavor.staging,
    _ => AppFlavor.dev,
  };

  static bool get isProd => flavor == AppFlavor.prod;

  /// True only when Supabase credentials were supplied via `--dart-define`.
  /// When false the app boots in offline/mock mode (mock auth + mock repos) so
  /// it always runs for local dev and demos instead of crashing to a blank
  /// screen. Real Supabase is used the moment both values are provided.
  static bool get isConfigured =>
      supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;
}
