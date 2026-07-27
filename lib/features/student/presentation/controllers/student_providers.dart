import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../finance/domain/entities/fee_challan.dart';
import '../../../finance/presentation/controllers/finance_providers.dart';
import '../../../students/domain/entities/student.dart';
import '../../../students/presentation/controllers/student_providers.dart' as admin;
import '../../data/repositories/mock/in_memory_student_repository.dart';
import '../../domain/entities/student_dashboard_summary.dart';
import '../../domain/repositories/student_repository.dart';

const demoStudentId = 'std-02';

final studentRepositoryProvider = Provider<StudentRepository>(
  (ref) => InMemoryStudentRepository(),
);

final currentStudentIdProvider = Provider<String>((ref) {
  final user = ref.watch(authControllerProvider).valueOrNull;
  if (user != null && user.role == AppRole.student) {
    if (user.id == 'demo-student') {
      return 'std-02'; // fallback for the old demo student
    }
    return user.id; // e.g. 'demo-student-ayeshanaeem' — matches the roster row
  }
  return 'std-02'; // default fallback
});

final currentStudentProvider = FutureProvider<Student?>((ref) async {
  final studentId = ref.watch(currentStudentIdProvider);
  final studentsList = await ref.watch(admin.studentsProvider.future);
  try {
    return studentsList.firstWhere((s) => s.id == studentId);
  } catch (_) {
    return null;
  }
});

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
  final studentId = ref.watch(currentStudentIdProvider);
  final result = await ref.watch(challanRepositoryProvider).fetchChallans();
  return result
      .map((all) => all.where((c) => c.studentId == studentId).toList())
      .getOrElse((failure) => throw failure);
});