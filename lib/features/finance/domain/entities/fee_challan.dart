/// Domain entity — a single fee challan (invoice) issued to a student.
///
/// Pure Dart: no Flutter, no Supabase. `status` is one of
/// [FeeStatus.pending] / [FeeStatus.paid] / [FeeStatus.overdue].
library;

import 'package:freezed_annotation/freezed_annotation.dart';

part 'fee_challan.freezed.dart';

@freezed
class FeeChallan with _$FeeChallan {
  const FeeChallan._();

  const factory FeeChallan({
    required String id,
    required String schoolId,
    required String studentId,
    required String studentName,
    required String className,
    required String title,
    required double amount,
    required DateTime issueDate,
    required DateTime dueDate,
    required String status,
    DateTime? paidDate,
  }) = _FeeChallan;

  /// True once the due date has passed and the challan is still unpaid.
  bool get isOverdue =>
      status != 'paid' && dueDate.isBefore(DateTime.now());
}
