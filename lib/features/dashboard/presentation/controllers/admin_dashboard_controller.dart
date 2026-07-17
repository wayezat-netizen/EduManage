/// Controller for the Admin dashboard. Loads an [AdminDashboardSummary] via the
/// [DashboardRepository] and exposes it as async state the page watches.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/admin_dashboard_summary.dart';
import 'dashboard_providers.dart';

class AdminDashboardController extends AsyncNotifier<AdminDashboardSummary> {
  @override
  Future<AdminDashboardSummary> build() async {
    final result = await ref
        .watch(dashboardRepositoryProvider)
        .adminDashboard();
    return result.getOrElse((failure) => throw failure);
  }
}

final adminDashboardControllerProvider =
    AsyncNotifierProvider<AdminDashboardController, AdminDashboardSummary>(
      AdminDashboardController.new,
    );
