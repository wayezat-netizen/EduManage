/// Student module wiring + controllers.
///
/// ── PHASE 1: [studentRepositoryProvider] returns the in-memory mock, and the
/// fee view reuses the SHARED finance [challanRepositoryProvider] read-only
/// (build_plan §4C integration contract: Wayez writes challans, the student
/// reads only their own).
/// ── PHASE 2: swap [studentRepositoryProvider] to Supabase; the fee read stays
/// on the same shared repo (RLS enforces "student sees only own rows").
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../finance/domain/entities/fee_challan.dart';
import '../../../finance/presentation/controllers/finance_providers.dart';
import '../../data/repositories/mock/in_memory_student_repository.dart';
import '../../domain/entities/student_dashboard_summary.dart';
import '../../domain/repositories/student_repository.dart';

/// The signed-in student in the Phase-1 demo (a fixed seed id). In Phase 2 this
/// comes from the authenticated profile; RLS then scopes rows server-side.
const demoStudentId = 'std-02';

/// ⟵ PHASE-2 SWAP POINT.
final studentRepositoryProvider = Provider<StudentRepository>(
  (ref) => InMemoryStudentRepository(),
);

class StudentDashboardController extends AsyncNotifier<StudentDashboardSummary> {
  @override
  Future<StudentDashboardSummary> build() async {
    final result = await ref.watch(studentRepositoryProvider).dashboard();
    final summary = result.getOrElse((failure) => throw failure);
    // "Fees Due" is DERIVED from the shared finance challans (the same repo
    // Wayez writes), not a static number — so the dashboard KPI can never
    // disagree with this student's Fee Status page (build_plan §4C contract).
    final challans = await ref.watch(studentFeeChallansProvider.future);
    final due = challans
        .where((c) => c.status != FeeStatus.paid)
        .fold<double>(0, (sum, c) => sum + c.amount);
    return summary.copyWith(feesDue: due);
  }
}

final studentDashboardControllerProvider =
    AsyncNotifierProvider<StudentDashboardController, StudentDashboardSummary>(
  StudentDashboardController.new,
);

/// This student's own challans (read-only) — sourced from the shared finance
/// repository and filtered to [demoStudentId].
final studentFeeChallansProvider = FutureProvider<List<FeeChallan>>((ref) async {
  final result = await ref.watch(challanRepositoryProvider).fetchChallans();
  return result
      .map((all) => all.where((c) => c.studentId == demoStudentId).toList())
      .getOrElse((failure) => throw failure);
});
