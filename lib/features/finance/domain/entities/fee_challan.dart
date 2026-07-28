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
    String? challanNo,
    int? installmentNumber,
    String? contactNo,
    String? guardianCnic,
    String? schoolAccountNo,
    String? footerNote,
  }) = _FeeChallan;

  bool get isOverdue => status != 'paid' && dueDate.isBefore(DateTime.now());

  String get issueDateFormatted =>
      '${issueDate.day.toString().padLeft(2, '0')}-'
      '${issueDate.month.toString().padLeft(2, '0')}-'
      '${issueDate.year}';
}