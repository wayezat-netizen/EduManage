/// Global dependency-injection providers.
///
/// The Supabase client is the one shared piece of infrastructure every data
/// source depends on. Feature repositories expose their own providers that
/// read [supabaseClientProvider].
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// The initialized Supabase client (see `Supabase.initialize` in main.dart).
final supabaseClientProvider =
    Provider<SupabaseClient>((ref) => Supabase.instance.client);
