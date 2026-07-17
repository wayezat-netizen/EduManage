/// Global dependency-injection providers.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// NOTE: Not initialized anywhere. Only exists so imports across the
/// codebase resolve. Do not call any method on this — it will throw
/// since Supabase.initialize() is never run.
final supabaseClientProvider = Provider<SupabaseClient>((ref) {
  throw UnimplementedError(
    'Supabase is disconnected in this build. '
    'This provider should not be called.',
  );
});
