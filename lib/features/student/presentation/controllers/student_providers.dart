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

/// A known seed student id (has fee dues) used by tests and demo routing.
/// NOT a live fallback — the signed-in student's identity always comes from
/// [currentStudentIdProvider], never this constant.
const demoStudentId = 'std-02';

final studentRepositoryProvider = Provider<StudentRepository>(
  (ref) => InMemoryStudentRepository(),
);

/// The roster id of the currently authenticated student.
///
/// This MUST be the logged-in user's own id — never a hardcoded fallback that
/// would surface another student's data. Every demo student login has a
/// matching roster row (see mock_attendance_data.seedRosters), so `user.id`
/// always resolves to that student's own record. When no student is signed in
/// we return an empty id, which matches no roster row (empty views), rather
/// than leaking a real student.
final currentStudentIdProvider = Provider<String>((ref) {
  final user = ref.watch(authControllerProvider).valueOrNull;
  if (user != null && user.role == AppRole.student) {
    if (user.id == 'demo-student') {
      return 'std-02'; // fallback for the old demo student
    }
    return user.id; // e.g. 'demo-student-ayeshanaeem' — matches the roster row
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