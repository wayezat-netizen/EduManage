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

/// Teacher dropdown ke liye — staff table se.
final classTeachersProvider =
    FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  final rows = await Supabase.instance.client
      .from('staff')
      .select('id, full_name')
      .order('full_name');
  return (rows as List).cast<Map<String, dynamic>>();
});