import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/entities/term.dart';
import '../../domain/repositories/term_repository.dart';
import '../../domain/repositories/supabase/supabase_term_repository.dart';

final termRepositoryProvider = Provider<TermRepository>((ref) {
  return SupabaseTermRepository(Supabase.instance.client);
});

final termsProvider = FutureProvider.autoDispose<List<Term>>((ref) async {
  return ref.watch(termRepositoryProvider).getTerms();
});
