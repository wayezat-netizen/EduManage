/// Dashboard module dependency wiring.
///
/// ── PHASE 1 (current): [dashboardRepositoryProvider] returns the in-memory
/// mock that aggregates the other modules' seed data.
/// ── PHASE 2: swap it to a Supabase-backed aggregate. The presentation layer
/// depends only on the domain interface, so nothing else changes.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repositories/mock/in_memory_dashboard_repository.dart';
import '../../domain/repositories/dashboard_repository.dart';

/// ⟵ PHASE-2 SWAP POINT (see library doc above).
final dashboardRepositoryProvider = Provider<DashboardRepository>(
  (ref) => InMemoryDashboardRepository(),
);
