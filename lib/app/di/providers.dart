/// Global dependency-injection providers.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Returns the live Supabase client. Safe to call once
/// SupabaseConfig.initialize() has run in main() before runApp().
final supabaseClientProvider = Provider<SupabaseClient>((ref) {
  return Supabase.instance.client;
});