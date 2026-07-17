/// Student module wiring + controllers.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../finance/domain/entities/fee_challan.dart';
import '../../../finance/presentation/controllers/finance_providers.dart';
import '../../data/repositories/mock/in_memory_student_repository.dart';
import '../../domain/entities/student_dashboard_summary.dart';
import '../../domain/repositories/student_repository.dart';

const demoStudentId = 'std-02';

final studentRepositoryProvider = Provider<StudentRepository>(
  (ref) => InMemoryStudentRepository(),
);

class StudentDashboardController
    extends AsyncNotifier<StudentDashboardSummary> {
  @override
  Future<StudentDashboardSummary> build() async {
    final result = await ref.watch(studentRepositoryProvider).dashboard();
    final summary = result.getOrElse((failure) => throw failure);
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

final studentFeeChallansProvider = FutureProvider<List<FeeChallan>>((
  ref,
) async {
  final result = await ref.watch(challanRepositoryProvider).fetchChallans();
  return result
      .map((all) => all.where((c) => c.studentId == demoStudentId).toList())
      .getOrElse((failure) => throw failure);
});
