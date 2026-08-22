/// Dashboard module dependency wiring.
///
/// [dashboardRepositoryProvider] aggregates the live repositories — roster,
/// staff, challans, attendance — so every KPI agrees with the module it links
/// to. It used to return an in-memory aggregate over the seed files, which
/// reported a school that did not exist.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../finance/domain/entities/fee_plan.dart';
import '../../../finance/presentation/controllers/finance_providers.dart';
import '../../../students/domain/entities/registration.dart';
import '../../../students/presentation/controllers/student_providers.dart';
import '../../data/repositories/live_dashboard_repository.dart';
import '../../domain/repositories/dashboard_repository.dart';

final dashboardRepositoryProvider = Provider<DashboardRepository>(
  (ref) => LiveDashboardRepository(ref),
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
/// dashboard's Recent Admissions table resolves a display figure by joining the
/// applicant's class against the school's class fee plans instead of adding a
/// fee field to the registration entity itself.
///
/// This reads the real [feePlanRepositoryProvider]; it used to join against the
/// finance seed, so it quoted a fee no admin had ever entered.
final classFeeByNameProvider = FutureProvider<Map<String, double>>((ref) async {
  final plans = await ref
      .watch(feePlanRepositoryProvider)
      .fetchClassPlans();
  return {
    for (final plan in plans.getOrElse((_) => const <FeePlan>[]))
      if (plan.className.isNotEmpty) plan.className: plan.baseTotal,
  };
});
