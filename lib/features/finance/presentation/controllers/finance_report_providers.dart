/// Read-only providers for the report screens. Complete Fee Reports switches
/// between the per-class and per-student breakdowns; Yearly Reports reads the
/// per-academic-year rows. All derive from [feeReportRepositoryProvider], so
/// they recompute when the underlying challans change (e.g. a mark-paid).
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/finance_report.dart';
import 'finance_providers.dart';

final feeByClassProvider = FutureProvider<List<NamedSummary>>((ref) async {
  ref.watch(challanRepositoryProvider); // recompute after challan mutations
  final result = await ref.watch(feeReportRepositoryProvider).byClass();
  return result.getOrElse((failure) => throw failure);
});

final feeByStudentProvider = FutureProvider<List<NamedSummary>>((ref) async {
  ref.watch(challanRepositoryProvider);
  final result = await ref.watch(feeReportRepositoryProvider).byStudent();
  return result.getOrElse((failure) => throw failure);
});

final yearlyReportProvider = FutureProvider<List<YearlySummary>>((ref) async {
  final result = await ref.watch(feeReportRepositoryProvider).yearly();
  return result.getOrElse((failure) => throw failure);
});
