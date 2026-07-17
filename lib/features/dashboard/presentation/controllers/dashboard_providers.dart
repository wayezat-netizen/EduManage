/// Dashboard module dependency wiring.
///
/// ── PHASE 1 (current): [dashboardRepositoryProvider] returns the in-memory
/// mock that aggregates the other modules' seed data.
/// ── PHASE 2: swap it to a Supabase-backed aggregate. The presentation layer
/// depends only on the domain interface, so nothing else changes.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../finance/data/repositories/mock/mock_finance_data.dart';
import '../../../students/domain/entities/registration.dart';
import '../../../students/presentation/controllers/student_providers.dart';
import '../../data/repositories/mock/in_memory_dashboard_repository.dart';
import '../../domain/repositories/dashboard_repository.dart';

/// ⟵ PHASE-2 SWAP POINT (see library doc above).
final dashboardRepositoryProvider = Provider<DashboardRepository>(
  (ref) => InMemoryDashboardRepository(),
);

/// The 5 most recent admissions, for the dashboard's Recent Admissions table.
/// Reuses the same [registrationsProvider] the Admission Queue reads — no
/// second admissions entity, just the newest slice of the one source.
final recentAdmissionsProvider = Provider<AsyncValue<List<Registration>>>((
  ref,
) {
  return ref.watch(registrationsProvider).whenData((all) {
    final sorted = [...all]
      ..sort((a, b) => b.createdDate.compareTo(a.createdDate));
    return sorted.take(5).toList();
  });
});

/// [Registration] deliberately carries no fee (see its own doc comment) — the
/// dashboard's Recent Admissions table resolves a display figure by joining
/// the applicant's class against the class fee-plan seed instead of adding a
/// fee field to the registration entity itself.
double? feeForClassName(String? className) {
  if (className == null) return null;
  for (final plan in seedClassPlans()) {
    if (plan.className == className) return plan.baseTotal;
  }
  return null;
}
