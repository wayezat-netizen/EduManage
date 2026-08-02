/// Environment + flavor configuration.
///
/// Supabase credentials are hardcoded here directly (no --dart-define).
/// Fine for a school/internship project; for a public repo you'd want to
/// keep this file out of git via .gitignore instead.
library;

enum AppFlavor { dev, staging, prod }

class AppConfig {
  const AppConfig._();

  // ── Supabase credentials ──
  static const String supabaseUrl = 'https://zxjyjnucjkemyxrwhwgb.supabase.co';
  static const String supabaseAnonKey = 'sb_publishable_8sWEBn2bUDjHw09IfP3jTw_HLhQEgBC';

  static const AppFlavor flavor = AppFlavor.dev;

  static bool get isProd => flavor == AppFlavor.prod;

  /// True once both values above are filled in. Controls whether the app
  /// uses real Supabase repos or falls back to offline/mock mode.
  static bool get isConfigured =>
      supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;
}