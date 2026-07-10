import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/entities/section.dart';
import '../../domain/repositories/section_repository.dart';
import '../../domain/repositories/supabase/supabase_section_repository.dart';

final sectionRepositoryProvider = Provider<SectionRepository>((ref) {
  return SupabaseSectionRepository(Supabase.instance.client);
});

final sectionsProvider = FutureProvider.autoDispose<List<Section>>((ref) async {
  final repo = ref.watch(sectionRepositoryProvider);
  return repo.getSections();
});