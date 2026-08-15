import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../finance/domain/entities/fee_challan.dart';
import '../../../finance/presentation/controllers/finance_providers.dart';
import '../../../students/domain/entities/student.dart';
import '../../../students/presentation/controllers/student_providers.dart' as admin;
import '../../../finance/domain/entities/fee_payment.dart';
import '../../../finance/presentation/controllers/challan_controller.dart';
import '../../data/repositories/mock/in_memory_student_repository.dart';
import '../../domain/entities/student_dashboard_summary.dart';
import '../../domain/repositories/student_repository.dart';

/// A known seed student id (has fee dues) used by tests and demo routing.
/// NOT a live fallback — the signed-in student's identity always comes from
/// [currentStudentIdProvider], never this constant.
const demoStudentId = 'std-02';

final studentRepositoryProvider = Provider<StudentRepository>(
  (ref) => InMemoryStudentRepository(),
);

/// The roster id of the currently authenticated student.
///
/// Real Supabase DB: the signed-in student's `profiles.student_id` points to
/// their `students.id`. That value is carried on [AppUser.studentId] and is the
/// primary source of truth. Falls back to the old demo id, then to `user.id`
/// for offline/mock logins. When no student is signed in we return an empty id,
/// which matches no roster row (empty views) rather than leaking a real student.
final currentStudentIdProvider = Provider<String>((ref) {
  final user = ref.watch(authControllerProvider).valueOrNull;
  if (user != null && user.role == AppRole.student) {
    // Real Supabase DB link: profiles.student_id => students.id
    if (user.studentId != null && user.studentId!.isNotEmpty) {
      return user.studentId!;
    }
    if (user.id == 'demo-student') {
      return 'std-02'; // fallback for the old demo student
    }
    return user.id; // offline/mock fallback
  }
  return '';
});

final currentStudentProvider = FutureProvider<Student?>((ref) async {
  final studentId = ref.watch(currentStudentIdProvider);
  final studentsList = await ref.watch(admin.studentsProvider.future);
  final user = ref.watch(authControllerProvider).valueOrNull;
  try {
    return studentsList.firstWhere(
      (s) => s.id == studentId || (user != null && s.email == user.email),
    );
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

final studentFeePaymentsProvider = FutureProvider<List<FeePayment>>((ref) async {
  final studentId = ref.watch(currentStudentIdProvider);
  final payments = await ref.watch(feePaymentsProvider.future);
  return payments.where((p) => p.studentId == studentId).toList();
});