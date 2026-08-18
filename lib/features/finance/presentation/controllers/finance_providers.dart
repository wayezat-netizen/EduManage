/// Finance dependency wiring (repositories) + realtime stream providers.
///
/// ── PHASE 2 (current): challan, finance-directory, fee-plan, and
/// scholarship repositories are all wired to Supabase-backed impls, each with
/// a graceful offline fallback to its in-memory mock (same guard pattern as
/// messaging). [feeReportRepositoryProvider] composes over whichever
/// [ChallanRepository] is wired, so it is Phase-agnostic.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/di/providers.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/config/app_config.dart';
import '../../data/datasources/fee_challan_remote_data_source.dart';
import '../../data/datasources/fee_plan_remote_data_source.dart';
import '../../data/datasources/scholarship_remote_data_source.dart';
import '../../data/repositories/challan_repository_impl.dart';
import '../../data/repositories/fee_plan_repository_impl.dart';
import '../../data/repositories/fee_report_repository_impl.dart';
import '../../data/repositories/scholarship_repository_impl.dart';
import '../../domain/entities/fee_plan.dart';
import '../../domain/entities/scholarship.dart';
import '../../data/repositories/mock/in_memory_challan_repository.dart';
import '../../data/repositories/mock/in_memory_fee_plan_repository.dart';
import '../../data/repositories/mock/in_memory_finance_directory_repository.dart';
import '../../data/repositories/mock/in_memory_scholarship_repository.dart';
import '../../data/repositories/supabase/supabase_finance_directory_repository.dart';
import '../../domain/repositories/challan_repository.dart';
import '../../domain/repositories/fee_plan_repository.dart';
import '../../domain/repositories/fee_report_repository.dart';
import '../../domain/repositories/finance_directory_repository.dart';
import '../../domain/repositories/scholarship_repository.dart';

final challanRepositoryProvider = Provider<ChallanRepository>((ref) {
  if (!AppConfig.isConfigured || !supabaseIsReady) {
    return InMemoryChallanRepository();
  }
  return ChallanRepositoryImpl(
    FeeChallanRemoteDataSource(ref.watch(supabaseClientProvider)),
  );
});

/// Fee plans (class + student). Offline fallback to the Hive mock if
/// Supabase isn't configured/reachable — same guard used by messaging.
final feePlanRepositoryProvider = Provider<FeePlanRepository>((ref) {
  if (!AppConfig.isConfigured || !supabaseIsReady) {
    return InMemoryFeePlanRepository();
  }
  return FeePlanRepositoryImpl(
    FeePlanRemoteDataSource(ref.watch(supabaseClientProvider)),
  );
});

/// Scholarships. Same offline fallback pattern.
final scholarshipRepositoryProvider = Provider<ScholarshipRepository>((ref) {
  if (!AppConfig.isConfigured || !supabaseIsReady) {
    return InMemoryScholarshipRepository();
  }
  return ScholarshipRepositoryImpl(
    ScholarshipRemoteDataSource(ref.watch(supabaseClientProvider)),
  );
});

final financeDirectoryRepositoryProvider =
    Provider<FinanceDirectoryRepository>((ref) {
      if (!AppConfig.isConfigured || !supabaseIsReady) {
        return InMemoryFinanceDirectoryRepository();
      }
      return SupabaseFinanceDirectoryRepository(
        ref.watch(supabaseClientProvider),
      );
    });

final feeReportRepositoryProvider = Provider<FeeReportRepository>(
  (ref) => FeeReportRepositoryImpl(ref.watch(challanRepositoryProvider)),
);

/// The approved scholarship percentage to apply to a student's tuition.
final tuitionDiscountProvider = FutureProvider.family<double, String>((
  ref,
  studentId,
) async {
  final result = await ref
      .watch(scholarshipRepositoryProvider)
      .fetchScholarships();
  final approved = result
      .getOrElse((_) => const [])
      .where(
        (s) =>
            s.studentId == studentId &&
            s.status == ScholarshipStatus.approved &&
            s.percentage != null &&
            (s.scope == ScholarshipScope.tuitionOnly ||
                s.scope == ScholarshipScope.both),
      );
  if (approved.isEmpty) return 0;
  return approved
      .map((s) => s.percentage!)
      .reduce((a, b) => a > b ? a : b)
      .clamp(0, 100);
});

// ── REALTIME STREAMS ────────────────────────────────────────────────────
// Supabase's `.stream()` can't carry the class/student-name joins the UI
// needs, so each stream just watches the raw table for *any* change and
// re-runs the joined fetch through the repository on every tick. Screens
// that `ref.watch` these StreamProviders update the moment any device
// inserts/edits/deletes a row — no manual refresh needed.

final classFeePlansStreamProvider = StreamProvider<List<FeePlan>>((ref) {
  final repo = ref.watch(feePlanRepositoryProvider);
  if (!AppConfig.isConfigured || !supabaseIsReady) {
    return Stream.fromFuture(
      repo.fetchClassPlans().then((r) => r.getOrElse((_) => const [])),
    );
  }
  return ref
      .watch(supabaseClientProvider)
      .from('fee_plans')
      .stream(primaryKey: ['id'])
      .asyncMap((_) async {
        final result = await repo.fetchClassPlans();
        return result.getOrElse((_) => const []);
      });
});

final studentFeePlansStreamProvider = StreamProvider<List<FeePlan>>((ref) {
  final repo = ref.watch(feePlanRepositoryProvider);
  if (!AppConfig.isConfigured || !supabaseIsReady) {
    return Stream.fromFuture(
      repo.fetchStudentPlans().then((r) => r.getOrElse((_) => const [])),
    );
  }
  return ref
      .watch(supabaseClientProvider)
      .from('fee_plans')
      .stream(primaryKey: ['id'])
      .asyncMap((_) async {
        final result = await repo.fetchStudentPlans();
        return result.getOrElse((_) => const []);
      });
});

final scholarshipsStreamProvider = StreamProvider<List<Scholarship>>((ref) {
  final repo = ref.watch(scholarshipRepositoryProvider);
  if (!AppConfig.isConfigured || !supabaseIsReady) {
    return Stream.fromFuture(
      repo.fetchScholarships().then((r) => r.getOrElse((_) => const [])),
    );
  }
  return ref
      .watch(supabaseClientProvider)
      .from('scholarships')
      .stream(primaryKey: ['id'])
      .asyncMap((_) async {
        final result = await repo.fetchScholarships();
        return result.getOrElse((_) => const []);
      });
});
