/// Controller for the Staff list screen. Holds the staff list and exposes the
/// write actions (add, edit, set status), refreshing state after each mutation.
/// All actions are explicit + confirmed in the UI (plan §1) — never bare links.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/staff.dart';
import 'staff_providers.dart';

class StaffListController extends AsyncNotifier<List<Staff>> {
  @override
  Future<List<Staff>> build() async {
    final result = await ref.watch(staffRepositoryProvider).fetchStaff();
    return result.getOrElse((failure) => throw failure);
  }

  Future<void> addStaff(Staff staff) async {
    final result = await ref.read(staffRepositoryProvider).addStaff(staff);
    await result.match(
      (failure) async => state = AsyncError(failure, StackTrace.current),
      (_) async => _refresh(),
    );
  }

  Future<void> updateStaff(Staff staff) async {
    final result = await ref.read(staffRepositoryProvider).updateStaff(staff);
    await result.match(
      (failure) async => state = AsyncError(failure, StackTrace.current),
      (_) async => _refresh(),
    );
  }

  /// The confirmed "Transfer / mark left ↔ reinstate" action.
  Future<void> setStatus({
    required String staffId,
    required String status,
  }) async {
    final result = await ref
        .read(staffRepositoryProvider)
        .setStatus(staffId: staffId, status: status);
    await result.match(
      (failure) async => state = AsyncError(failure, StackTrace.current),
      (_) async => _refresh(),
    );
  }

  Future<void> _refresh() async {
    state = const AsyncLoading();
    final result = await ref.read(staffRepositoryProvider).fetchStaff();
    state = result.match(
      (failure) => AsyncError(failure, StackTrace.current),
      AsyncData.new,
    );
  }
}

final staffListControllerProvider =
    AsyncNotifierProvider<StaffListController, List<Staff>>(
      StaffListController.new,
    );
