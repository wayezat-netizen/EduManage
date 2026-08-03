/// Global dependency-injection providers.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Returns the live Supabase client. Safe to call once
/// SupabaseConfig.initialize() has run in main() before runApp().
final supabaseClientProvider = Provider<SupabaseClient>((ref) {
  return Supabase.instance.client;
});

/// Whether a live Supabase client can actually be obtained.
///
/// `AppConfig.isConfigured` only says credentials are *present* — it is a
/// compile-time constant and is true even under `flutter test` and whenever
/// `SupabaseConfig.initialize()` failed (offline, bad key, no network). Reading
/// `Supabase.instance` in that state throws, which takes the whole provider
/// graph down instead of falling back to offline mode.
///
/// Every provider that chooses between a Supabase-backed repository and its
/// offline counterpart must gate on `AppConfig.isConfigured && supabaseIsReady`.
bool get supabaseIsReady {
  try {
    Supabase.instance.client;
    return true;
  } catch (_) {
    return false;
  }
}
