/// Controller for the Teacher dashboard. Loads a [TeacherDashboardSummary] via
/// the [TeacherRepository] and exposes it as async state the page watches.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../teachers/presentation/controllers/current_staff_provider.dart';
import '../../domain/entities/teacher_dashboard_summary.dart';
import 'teacher_providers.dart';

class TeacherDashboardController
    extends AsyncNotifier<TeacherDashboardSummary> {
  @override
  Future<TeacherDashboardSummary> build() async {
    final staffId = ref.watch(currentStaffIdProvider);
    final result = await ref
        .watch(teacherRepositoryProvider)
        .dashboard(staffId: staffId);
    return result.getOrElse((failure) => throw failure);
  }
}

final teacherDashboardControllerProvider =
    AsyncNotifierProvider<TeacherDashboardController, TeacherDashboardSummary>(
      TeacherDashboardController.new,
    );