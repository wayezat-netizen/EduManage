/// Domain entity — one receipt: money actually received against a challan.
///
/// Challans say what is owed; payments say what was taken, when, by what
/// means. Keeping them separate is what makes part payments, refunds-by-
/// correction and a day-book of collections possible — a single `paid` flag on
/// the challan cannot answer "what did we collect on the 3rd?".
///
/// Pure Dart: no Flutter, no Supabase.
library;

import 'package:freezed_annotation/freezed_annotation.dart';

part 'fee_payment.freezed.dart';

@freezed
class FeePayment with _$FeePayment {
  const FeePayment._();

  const factory FeePayment({
    required String id,
    required String schoolId,
    required String challanId,
    required String studentId,
    required String studentName,
    required String className,

    /// Amount received in this transaction (never the challan total).
    required double amount,
    required DateTime paidDate,

    /// One of [PaymentMethod].
    required String method,

    /// Human-readable receipt number handed to the payer.
    required String receiptNo,

    /// Free text — cheque number, depositor name, "paid by uncle", etc.
    String? note,

    /// Payment proof screenshot URL / base64 / path
    String? proofImageUrl,

    /// Verification status: 'pending', 'verified', 'rejected'
    @Default('verified') String verificationStatus,
    String? verifiedBy,
    DateTime? verifiedAt,
    String? rejectionReason,

    /// The challan's outstanding balance immediately after this payment, so a
    /// reprinted receipt still shows what it showed on the day.
    @Default(0) double balanceAfter,
  }) = _FeePayment;

  bool get settledTheChallan => balanceAfter <= 0;
}
