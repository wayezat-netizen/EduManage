import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/entities/school_class.dart';
import '../../domain/repositories/class_repository.dart';
import '../../domain/repositories/supabase/supabase_class_repository.dart';

final classRepositoryProvider = Provider<ClassRepository>((ref) {
  return SupabaseClassRepository(Supabase.instance.client);
});

final classesProvider = FutureProvider.autoDispose<List<SchoolClass>>((ref) async {
  return ref.watch(classRepositoryProvider).getClasses();
});