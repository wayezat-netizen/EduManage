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
import '../../domain/repositories/challan_repository.dart';
import '../../domain/repositories/fee_report_repository.dart';

/// ⟵ PHASE-2 SWAP POINT (see library doc above).
final challanRepositoryProvider = Provider<ChallanRepository>(
  (ref) => InMemoryChallanRepository(),
);

final feeReportRepositoryProvider = Provider<FeeReportRepository>(
  (ref) => FeeReportRepositoryImpl(ref.watch(challanRepositoryProvider)),
);
