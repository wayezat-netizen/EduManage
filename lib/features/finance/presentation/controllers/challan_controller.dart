/// Controller for the Challan screen. Holds the list of challans and exposes
/// the two write actions (mark paid, bulk generate), refreshing state and the
/// dashboard KPIs after each mutation.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/fee_challan.dart';
import '../../domain/entities/fee_plan.dart';
import 'finance_dashboard_controller.dart';
import 'finance_providers.dart';

class ChallanController extends AsyncNotifier<List<FeeChallan>> {
  @override
  Future<List<FeeChallan>> build() async {
    final result = await ref.watch(challanRepositoryProvider).fetchChallans();
    return result.getOrElse((failure) => throw failure);
  }

  Future<void> markPaid(String challanId) async {
    final repo = ref.read(challanRepositoryProvider);
    final result = await repo.markPaid(challanId);
    result.match(
      (failure) => state = AsyncError(failure, StackTrace.current),
      (_) => _refresh(),
    );
  }

  Future<void> generateForClass({
    required String className,
    required String title,
    required double amount,
    required DateTime dueDate,
  }) async {
    final repo = ref.read(challanRepositoryProvider);
    final result = await repo.generateForClass(
      className: className,
      title: title,
      amount: amount,
      dueDate: dueDate,
    );
    result.match(
      (failure) => state = AsyncError(failure, StackTrace.current),
      (_) => _refresh(),
    );
  }

  /// Splits a student fee plan into per-installment challan rows.
  Future<void> generateInstallmentChallans(FeePlan plan) async {
    final repo = ref.read(challanRepositoryProvider);
    final result = await repo.generateInstallmentChallans(plan);
    result.match(
      (failure) => state = AsyncError(failure, StackTrace.current),
      (_) => _refresh(),
    );
  }

  Future<void> editChallan(FeeChallan challan) async {
    final repo = ref.read(challanRepositoryProvider);
    final result = await repo.editChallan(challan);
    result.match(
      (failure) => state = AsyncError(failure, StackTrace.current),
      (_) => _refresh(),
    );
  }

  /// Reloads challans and invalidates the dashboard so KPIs recompute.
  Future<void> _refresh() async {
    ref.invalidate(financeDashboardControllerProvider);
    state = const AsyncLoading();
    final result = await ref.read(challanRepositoryProvider).fetchChallans();
    state = result.match(
      (failure) => AsyncError(failure, StackTrace.current),
      AsyncData.new,
    );
  }
}

final challanControllerProvider =
    AsyncNotifierProvider<ChallanController, List<FeeChallan>>(
      ChallanController.new,
    );
