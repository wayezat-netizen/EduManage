/// Controllers for the fee-plan screens plus the directory-derived work queues.
///
/// [ClassFeePlanController] / [StudentFeePlanController] hold the two tiers of
/// [FeePlan] and expose save/delete. The New Classes / New Admission queues are
/// pure [FutureProvider]s derived from the directory minus whatever already has
/// a plan — so they recompute automatically when a plan is saved.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/fee_plan.dart';
import '../../domain/entities/finance_refs.dart';
import 'finance_providers.dart';

// ── Directory (read-only roster) ─────────────────────────────────────────────

final classesProvider = FutureProvider<List<ClassRef>>((ref) async {
  final result = await ref
      .watch(financeDirectoryRepositoryProvider)
      .fetchClasses();
  return result.getOrElse((failure) => throw failure);
});

final studentsProvider = FutureProvider<List<StudentRef>>((ref) async {
  final result = await ref
      .watch(financeDirectoryRepositoryProvider)
      .fetchStudents();
  return result.getOrElse((failure) => throw failure);
});

// ── Class fee plans ──────────────────────────────────────────────────────────

class ClassFeePlanController extends AsyncNotifier<List<FeePlan>> {
  @override
  Future<List<FeePlan>> build() async {
    final result = await ref.watch(feePlanRepositoryProvider).fetchClassPlans();
    return result.getOrElse((failure) => throw failure);
  }

  Future<void> save(FeePlan plan) async {
    await ref.read(feePlanRepositoryProvider).savePlan(plan);
    await _reload();
  }

  Future<void> delete(String id) async {
    await ref.read(feePlanRepositoryProvider).deletePlan(id);
    await _reload();
  }

  Future<void> _reload() async {
    state = const AsyncLoading();
    final result = await ref.read(feePlanRepositoryProvider).fetchClassPlans();
    state = result.match(
      (failure) => AsyncError(failure, StackTrace.current),
      AsyncData.new,
    );
  }
}

final classFeePlanControllerProvider =
    AsyncNotifierProvider<ClassFeePlanController, List<FeePlan>>(
      ClassFeePlanController.new,
    );

/// Classes that still need a class-level fee plan (New Classes work queue).
final classesWithoutPlanProvider = FutureProvider<List<ClassRef>>((ref) async {
  final classes = await ref.watch(classesProvider.future);
  final plans = await ref.watch(classFeePlanControllerProvider.future);
  final planned = plans.map((p) => p.classId).whereType<String>().toSet();
  return classes.where((c) => !planned.contains(c.id)).toList();
});

// ── Student fee plans ────────────────────────────────────────────────────────

class StudentFeePlanController extends AsyncNotifier<List<FeePlan>> {
  @override
  Future<List<FeePlan>> build() async {
    final result = await ref
        .watch(feePlanRepositoryProvider)
        .fetchStudentPlans();
    return result.getOrElse((failure) => throw failure);
  }

  /// Persists [plan] and returns the saved copy (with its assigned id) so the
  /// caller can chain installment-challan generation, or null on failure.
  Future<FeePlan?> save(FeePlan plan) async {
    final result = await ref.read(feePlanRepositoryProvider).savePlan(plan);
    await _reload();
    return result.toNullable();
  }

  Future<void> delete(String id) async {
    await ref.read(feePlanRepositoryProvider).deletePlan(id);
    await _reload();
  }

  Future<void> _reload() async {
    state = const AsyncLoading();
    final result = await ref
        .read(feePlanRepositoryProvider)
        .fetchStudentPlans();
    state = result.match(
      (failure) => AsyncError(failure, StackTrace.current),
      AsyncData.new,
    );
  }
}

final studentFeePlanControllerProvider =
    AsyncNotifierProvider<StudentFeePlanController, List<FeePlan>>(
      StudentFeePlanController.new,
    );

/// Students that still need a per-student fee plan (New Admission work queue).
final studentsWithoutPlanProvider = FutureProvider<List<StudentRef>>((
  ref,
) async {
  final students = await ref.watch(studentsProvider.future);
  final plans = await ref.watch(studentFeePlanControllerProvider.future);
  final planned = plans.map((p) => p.studentId).whereType<String>().toSet();
  return students.where((s) => !planned.contains(s.id)).toList();
});
