library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/di/providers.dart';
import '../../../../core/config/app_config.dart';
import '../../data/repositories/supabase_class_performance_repository.dart';
import '../../domain/entities/class_performance_record.dart';
import '../../domain/repositories/class_performance_repository.dart';

final classPerformanceRepositoryProvider = Provider<ClassPerformanceRepository>(
  (ref) => SupabaseClassPerformanceRepository(ref.watch(supabaseClientProvider)),
);

final classPerformanceTermsProvider = FutureProvider<List<String>>((ref) async {
  if (!AppConfig.isConfigured || !supabaseIsReady) return const [];
  final rows = await ref
      .watch(supabaseClientProvider)
      .from('terms')
      .select('name')
      .order('start_date');
  return [for (final row in rows) row['name'] as String]..sort();
});

final classPerformanceRecordsProvider = FutureProvider.autoDispose.family<
    List<ClassPerformanceRecord>,
    ({String sectionId, DateTime month, String? termName})>((ref, query) async {
  if (!AppConfig.isConfigured || !supabaseIsReady) return const [];
  final result = await ref.watch(classPerformanceRepositoryProvider).fetchMonthlyReport(
        sectionId: query.sectionId,
        month: query.month,
        termName: query.termName,
      );
  return result.getOrElse((failure) => throw failure);
});
