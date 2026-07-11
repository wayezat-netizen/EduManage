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

import '../../data/repositories/fee_report_repository_impl.dart';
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
