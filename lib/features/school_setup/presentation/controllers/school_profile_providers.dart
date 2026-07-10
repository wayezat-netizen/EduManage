import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../data/repositories/supabase/supabase_school_profile_repository.dart';
import '../../domain/entities/school_profile.dart';
import '../../domain/repositories/school_profile_repository.dart';

final schoolProfileRepositoryProvider = Provider<SchoolProfileRepository>((ref) {
  return SupabaseSchoolProfileRepository(Supabase.instance.client);
});

final schoolProfileProvider = FutureProvider.autoDispose<SchoolProfile>((ref) async {
  final repo = ref.watch(schoolProfileRepositoryProvider);
  return repo.getProfile();
});