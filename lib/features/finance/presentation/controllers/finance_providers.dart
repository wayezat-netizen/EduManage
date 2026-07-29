/// Finance dependency wiring (repositories).
///
/// ── PHASE 1 (current): [challanRepositoryProvider] returns the in-memory mock
/// so the UI is built and demoed without a backend (build_plan §8, Phase 1).
/// ── PHASE 2: swap that one provider to the Supabase-backed impl:
///
/// ```dart
/// final challanRepositoryProvider = Provider<ChallanRepository>(
///   (ref) => ChallanRepositoryImpl(
///     FeeChallanRemoteDataSource(ref.watch(supabaseClientProvider)),
///   ),
/// );
/// ```
///
/// Nothing in the presentation layer changes — it depends only on the domain
/// interfaces. [feeReportRepositoryProvider] composes over whichever
/// [ChallanRepository] is wired, so it is Phase-agnostic.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../data/repositories/fee_report_repository_impl.dart';
import '../../domain/entities/scholarship.dart';
import '../../data/repositories/mock/in_memory_challan_repository.dart';
import '../../data/repositories/mock/in_memory_fee_plan_repository.dart';
import '../../data/repositories/mock/in_memory_finance_directory_repository.dart';
import '../../data/repositories/mock/in_memory_scholarship_repository.dart';
import '../../data/repositories/mock/in_memory_transport_repository.dart';
import '../../domain/repositories/challan_repository.dart';
import '../../domain/repositories/fee_plan_repository.dart';
import '../../domain/repositories/fee_report_repository.dart';
import '../../domain/repositories/finance_directory_repository.dart';
import '../../domain/repositories/scholarship_repository.dart';
import '../../domain/repositories/transport_repository.dart';

// ── PHASE-2 SWAP POINTS ──────────────────────────────────────────────────────
// Each provider below returns the in-memory mock for Phase 1. In Phase 2, swap
// the body for the Supabase-backed impl (`*RepositoryImpl` over a
// `*RemoteDataSource`); nothing in presentation changes — it depends only on
// the domain interfaces.

/// ⟵ PHASE-2 SWAP POINT (see library doc above).
final challanRepositoryProvider = Provider<ChallanRepository>(
  (ref) => InMemoryChallanRepository(),
);

final feePlanRepositoryProvider = Provider<FeePlanRepository>(
  (ref) => InMemoryFeePlanRepository(),
);

final scholarshipRepositoryProvider = Provider<ScholarshipRepository>(
  (ref) => InMemoryScholarshipRepository(),
);

final transportRepositoryProvider = Provider<TransportRepository>(
  (ref) => InMemoryTransportRepository(),
);

/// Read-only class/student roster. Phase 2: back with Ayesha's
/// `class_sections` / `students` tables (build_plan §4C).
final financeDirectoryRepositoryProvider = Provider<FinanceDirectoryRepository>(
  (ref) => InMemoryFinanceDirectoryRepository(),
);

final feeReportRepositoryProvider = Provider<FeeReportRepository>(
  (ref) => FeeReportRepositoryImpl(ref.watch(challanRepositoryProvider)),
);

/// The approved scholarship percentage to apply to a student's tuition.
///
/// Scholarships used to reach the bill only when granted inside the admission
/// flow — a plan re-saved later from Finance silently re-issued every challan
/// at full price and undid the award. Every challan run asks this now, so the
/// discount follows the student wherever their fees are recomputed.
///
/// Lives here (not in `fee_workflow.dart`) so the plan forms can reach it
/// without an import cycle; `fee_workflow.dart` re-exports it.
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
            // Scope is honoured: an admission-only award must not discount
            // tuition. Only awards that actually touch tuition count here.
            (s.scope == ScholarshipScope.tuitionOnly ||
                s.scope == ScholarshipScope.both),
      );
  if (approved.isEmpty) return 0;
  // Most generous award wins if a student somehow holds more than one.
  return approved
      .map((s) => s.percentage!)
      .reduce((a, b) => a > b ? a : b)
      .clamp(0, 100);
});
