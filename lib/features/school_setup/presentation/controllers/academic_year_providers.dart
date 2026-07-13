import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/entities/academic_year.dart';
import '../../domain/repositories/academic_year_repository.dart';
import '../../domain/repositories/supabase/supabase_academic_year_repository.dart';

final academicYearRepositoryProvider = Provider<AcademicYearRepository>((ref) {
  return SupabaseAcademicYearRepository(Supabase.instance.client);
});

final academicYearsProvider =
    FutureProvider.autoDispose<List<AcademicYear>>((ref) async {
  return ref.watch(academicYearRepositoryProvider).getAcademicYears();
});
