/// Controller for the Challan screen. Holds the list of challans and exposes
/// the two write actions (mark paid, bulk generate), refreshing state and the
/// dashboard KPIs after each mutation.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/fee_challan.dart';
import '../../domain/entities/fee_payment.dart';
import '../../domain/entities/fee_plan.dart';
import 'finance_dashboard_controller.dart';
import 'finance_providers.dart';

/// Every receipt on file, newest first — the collections ledger.
final feePaymentsProvider = FutureProvider<List<FeePayment>>((ref) async {
  final result = await ref.watch(challanRepositoryProvider).fetchPayments();
  return result.getOrElse((_) => const []);
});

/// One student's challans, from the ledger every other fee screen reads.
///
/// The one place a per-student fee position is derived, so the admin's student
/// directory, the student's own Fee Status page and any report can never
/// disagree about what a student owes.
final challansForStudentProvider =
    FutureProvider.family<List<FeeChallan>, String>((ref, studentId) async {
  if (studentId.isEmpty) return const [];
  final result = await ref.watch(challanRepositoryProvider).fetchChallans();
  return result
      .map((all) => [
            for (final c in all)
              if (c.studentId == studentId) c,
          ])
      .getOrElse((failure) => throw failure);
});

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

  /// Issues a student fee plan's challan rows: joining fees + first tuition
  /// share on the first, tuition alone thereafter.
  Future<void> generateInstallmentChallans(
    FeePlan plan, {
    double tuitionDiscountPercent = 0,
  }) async {
    final repo = ref.read(challanRepositoryProvider);
    final result = await repo.generateInstallmentChallans(
      plan,
      tuitionDiscountPercent: tuitionDiscountPercent,
    );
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

  /// Take money at the counter. Throws the failure so a form can surface it —
  /// "that's more than the balance" belongs beside the field, not in the
  /// screen's error state.
  Future<FeePayment> recordPayment({
    required String challanId,
    required double amount,
    required String method,
    String? note,
    String? proofImageUrl,
  }) async {
    final repo = ref.read(challanRepositoryProvider);
    final result = await repo.recordPayment(
      challanId: challanId,
      amount: amount,
      method: method,
      note: note,
      proofImageUrl: proofImageUrl,
    );
    final payment = result.getOrElse((f) => throw Exception(f.message));
    await _refresh();
    ref.invalidate(feePaymentsProvider);
    return payment;
  }

  /// Month-end: roll unpaid balances onto each student's next challan, then
  /// issue this month's tuition challans. Returns a one-line summary for the
  /// confirmation snackbar.
  Future<String> runMonthEnd(List<FeePlan> studentPlans) async {
    final repo = ref.read(challanRepositoryProvider);
    final carried = (await repo.carryForwardOverdue()).getOrElse(
      (f) => throw Exception(f.message),
    );
    final issued = (await repo.issueMonthlyChallans(
      studentPlans: studentPlans,
    )).getOrElse((f) => throw Exception(f.message));
    await _refresh();
    return '${issued.length} challan(s) issued · '
        '${carried.length} balance(s) carried forward';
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
