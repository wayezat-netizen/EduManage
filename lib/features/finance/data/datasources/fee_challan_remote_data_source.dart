/// Raw Supabase reads/writes for fee_challans + payments.
/// No Either/Failure wrapping here   that's the repository's job.
library;

import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/constants/app_constants.dart';

import '../../domain/entities/fee_challan.dart';
import '../../domain/entities/fee_payment.dart';

class FeeChallanRemoteDataSource {
  FeeChallanRemoteDataSource(this._client);
  final SupabaseClient _client;

  /// Receipts live in `payments`. Every migration from 0005 on defines that
  /// table, and it is the one `record_fee_payment` writes into — including the
  /// proof/verification columns. The legacy `fee_payments` table this used to
  /// read has none of them, so a proof written by the RPC was never readable
  /// back and a verification write failed with 42703.
  static const _paymentsTable = 'payments';

  static const _challanSelect =
      '*, students(full_name, roll_no, class_id, classes(name))';

  static const _paymentSelect = '*, students(full_name, class_id, classes(name))';

  /// A Postgres timestamp/date column, or null when the row does not carry it.
  /// Live rows have been seen with the column absent entirely, which a bare
  /// `DateTime.parse` turned into a TypeError that took the screen down.
  static DateTime? _dateOrNull(Object? value) {
    if (value is DateTime) return value;
    if (value is String && value.isNotEmpty) return DateTime.tryParse(value);
    return null;
  }

  static double _num(Object? value, [double fallback = 0]) =>
      value is num ? value.toDouble() : fallback;

  /// A text column. A non-string value is stringified rather than dropped —
  /// losing an `id` to a type mismatch would silently unmatch the row from its
  /// challan, which is worse than showing an unexpected shape.
  static String _str(Object? value, [String fallback = '']) => switch (value) {
    null => fallback,
    String s => s,
    _ => '$value',
  };

  FeeChallan _mapChallan(Map<String, dynamic> r) {
    final student = r['students'] as Map<String, dynamic>?;
    final klass = student?['classes'] as Map<String, dynamic>?;
    // Every field the schema does not guarantee NOT NULL is read defensively:
    // one gap in one row must show as a blank on the voucher, not take the
    // whole Fee Status / challan screen down with a TypeError.
    return FeeChallan(
      id: _str(r['id']),
      schoolId: _str(r['school_id']),
      studentId: _str(r['student_id']),
      studentName: _str(student?['full_name']),
      className: _str(klass?['name']),
      title: _str(r['title'], 'Fee Challan'),
      amount: _num(r['amount']),
      issueDate: _dateOrNull(r['issue_date']) ?? DateTime.now(),
      dueDate: _dateOrNull(r['due_date']) ?? DateTime.now(),
      status: _str(r['status'], 'pending'),
      paidDate: _dateOrNull(r['paid_date']),
      challanNo: r['challan_no'],
      installmentNumber: (r['installment_number'] as num?)?.toInt(),
      feePlanId: r['fee_plan_id'],
      contactNo: r['contact_no'],
      guardianCnic: r['guardian_cnic'],
      schoolAccountNo: r['school_account_no'],
      footerNote: r['footer_note'],
      amountPaid: (r['amount_paid'] as num?)?.toDouble() ?? 0,
      arrears: (r['arrears'] as num?)?.toDouble() ?? 0,
      carriedToChallanId: r['carried_to_challan_id'],
      billingPeriod: r['billing_period'],
    );
  }

  FeePayment _mapPayment(Map<String, dynamic> r) {
    final student = r['students'] as Map<String, dynamic>?;
    final klass = student?['classes'] as Map<String, dynamic>?;
    final id = _str(r['id']);
    // `payments` names the column `paid_at`; `paid_date` is kept as a fallback
    // so rows carried over from the legacy table still read.
    final paidAt =
        _dateOrNull(r['paid_at']) ??
        _dateOrNull(r['paid_date']) ??
        _dateOrNull(r['submitted_at']) ??
        _dateOrNull(r['created_at']) ??
        DateTime.now();
    return FeePayment(
      id: id,
      schoolId: _str(r['school_id']),
      challanId: _str(r['challan_id']),
      studentId: _str(r['student_id']),
      studentName: _str(student?['full_name']),
      className: _str(klass?['name']),
      amount: _num(r['amount']),
      paidDate: paidAt,
      method: _str(r['method'], 'cash'),
      receiptNo: _str(
        r['receipt_no'],
        id.length >= 8 ? id.substring(0, 8) : id,
      ),
      note: r['note'] as String?,
      proofImageUrl: r['proof_image_url'] as String?,
      verificationStatus: _str(r['verification_status'], 'verified'),
      verifiedBy: r['verified_by'] as String?,
      verifiedAt: _dateOrNull(r['verified_at']),
      rejectionReason: r['rejection_reason'] as String?,
      balanceAfter: _num(r['balance_after']),
    );
  }

  // -- reads --------------------------------------------------
  Future<List<FeeChallan>> fetchChallans() async {
    final rows = await _client
        .from('fee_challans')
        .select(_challanSelect)
        .order('issue_date', ascending: false);
    return rows.map<FeeChallan>(_mapChallan).toList();
  }

  Future<List<FeePayment>> fetchPayments() async {
    final rows = await _client
        .from(_paymentsTable)
        .select(_paymentSelect)
        .order('paid_at', ascending: false);
    return rows.map<FeePayment>(_mapPayment).toList();
  }

  /// [sectionName] is a SECTION name (e.g. "10-A"), not a grade name   each
  /// grade is split into a Boys section and a Girls section, and challans
  /// must be generated per-section so the two never end up in one batch.
  ///
  /// Resolves the section first, then looks up students by section_id. This
  /// separates two failure modes that used to look identical:
  ///   1. No section with this name exists at all (typo / deleted section)
  ///   2. The section exists but has zero students assigned to it
  Future<List<Map<String, dynamic>>> fetchStudentsInClass(
    String sectionName,
  ) async {
    final trimmedName = sectionName.trim();

    final sectionRows = await _client
        .from('sections')
        .select('id, name')
        .ilike('name', trimmedName);

    if (sectionRows.isEmpty) {
      throw Exception(
        'No section named "$trimmedName" exists in the sections table '
        '(check for typos or a stale dropdown value).',
      );
    }

    final sectionIds = sectionRows.map((c) => c['id'] as String).toList();

    return await _client
        .from('students')
        .select('id, school_id, full_name, section_id')
        .inFilter('section_id', sectionIds);
  }

  // -- writes -------------------------------------------------
  Future<FeeChallan> insertChallan(Map<String, dynamic> data) async {
    final row = await _client
        .from('fee_challans')
        .insert(data)
        .select(_challanSelect)
        .single();
    return _mapChallan(row);
  }

  Future<FeeChallan> updateChallan(
    String id,
    Map<String, dynamic> data,
  ) async {
    final row = await _client
        .from('fee_challans')
        .update(data)
        .eq('id', id)
        .select(_challanSelect)
        .single();
    return _mapChallan(row);
  }

  Future<void> deleteChallansForPlan(String planId) async {
    await _client.from('fee_challans').delete().eq('fee_plan_id', planId);
  }

  /// Atomic receipt + challan update via a Postgres RPC (avoids a race
  /// between two counters taking a payment on the same challan at once).
  Future<FeePayment> recordPayment({
    required String challanId,
    required String studentId,
    required String schoolId,
    required double amount,
    required String method,
    String? note,
    String? proofImageUrl,
    DateTime? paidDate,
  }) async {
    final when = paidDate ?? DateTime.now();
    try {
      final result = await _client.rpc(
        'record_fee_payment',
        params: {
          'p_challan_id': challanId,
          'p_student_id': studentId,
          'p_school_id': schoolId,
          'p_amount': amount,
          'p_method': method,
          'p_note': note,
          'p_paid_date': when.toIso8601String(),
          'p_proof_image_url': proofImageUrl,
        },
      );
      // The RPC returns the new `payments` row as jsonb (no student join).
      return _mapPayment(Map<String, dynamic>.from(result as Map));
    } on PostgrestException catch (e) {
      // 42703 is the deployed function reaching for a column the live schema
      // does not have (`fee_challans.deleted_at`), which fails EVERY call —
      // see `0020_repair_record_fee_payment.sql`. Anything else is a real
      // rejection from a working function (challan not found, amount over the
      // balance) and must reach the caller unchanged.
      if (e.code != _brokenRpcCode) rethrow;
      return _recordPaymentWithoutRpc(
        challanId: challanId,
        studentId: studentId,
        schoolId: schoolId,
        amount: amount,
        method: method,
        note: note,
        proofImageUrl: proofImageUrl,
        paidDate: when,
      );
    }
  }

  /// `record_fee_payment` failing because the deployed body does not match the
  /// deployed schema.
  static const _brokenRpcCode = '42703';

  /// The same receipt the RPC writes, done in client calls.
  ///
  /// Used ONLY when the RPC is the broken build. It is a deliberate
  /// second-best: the function takes `for update` on the challan row, and this
  /// cannot, so two counters settling the same challan in the same instant
  /// could both read the old `amount_paid`. The alternative is what the school
  /// has today — every payment failing, at the counter and in the portal
  /// alike. The moment migration 0020 is applied the RPC stops raising 42703
  /// and this path is never taken again, with no code change.
  ///
  /// The maths, the pending/verified rule and the receipt format are copied
  /// from 0020 exactly so a payment recorded either way is indistinguishable.
  Future<FeePayment> _recordPaymentWithoutRpc({
    required String challanId,
    required String studentId,
    required String schoolId,
    required double amount,
    required String method,
    required String? note,
    required String? proofImageUrl,
    required DateTime paidDate,
  }) async {
    final challan = await _client
        .from('fee_challans')
        .select('id, student_id, amount, arrears, amount_paid')
        .eq('id', challanId)
        .eq('school_id', schoolId)
        .maybeSingle();
    if (challan == null) throw Exception('Challan not found');
    if (_str(challan['student_id']) != studentId) {
      throw Exception('Challan/student mismatch');
    }
    if (amount <= 0) {
      throw Exception('Payment amount must be greater than zero');
    }

    final due = _num(challan['amount']) + _num(challan['arrears']);
    final alreadyPaid = _num(challan['amount_paid']);
    if (amount > due - alreadyPaid) {
      throw Exception('Payment exceeds the current outstanding balance');
    }

    // A proof means the payment is a submission awaiting the counter's
    // verification, so it does not settle anything yet.
    final isPending = proofImageUrl != null;
    final newPaid = alreadyPaid + (isPending ? 0 : amount);
    final now = DateTime.now();
    final receipt =
        'RCP-${now.millisecondsSinceEpoch}-'
        '${challanId.replaceAll('-', '').substring(0, 6)}';

    final row = await _client
        .from(_paymentsTable)
        .insert({
          'school_id': schoolId,
          'challan_id': challanId,
          'student_id': studentId,
          'amount': amount,
          'method': method,
          'paid_at': paidDate.toIso8601String(),
          'submitted_at': now.toIso8601String(),
          'receipt_no': receipt,
          'note': note,
          'proof_image_url': proofImageUrl,
          'verification_status': isPending ? 'pending' : 'verified',
          'balance_after': (due - newPaid).clamp(0, double.infinity),
        })
        .select(_paymentSelect)
        .single();

    if (!isPending) {
      await _client
          .from('fee_challans')
          .update({
            'amount_paid': newPaid,
            'status': newPaid >= due ? FeeStatus.paid : FeeStatus.partial,
            if (newPaid >= due) 'paid_date': paidDate.toIso8601String(),
            'updated_at': now.toIso8601String(),
          })
          .eq('id', challanId);
    }
    return _mapPayment(row);
  }

  Future<FeePayment> verifyPayment({
    required String paymentId,
    required bool approve,
    String? rejectionReason,
  }) async {
    final result = await _client.rpc(
      'verify_fee_payment',
      params: {
        'p_payment_id': paymentId,
        'p_approve': approve,
        'p_rejection_reason': rejectionReason,
      },
    );
    return _mapPayment(Map<String, dynamic>.from(result as Map));
  }

  Future<FeePayment> updatePayment(String id, Map<String, dynamic> data) async {
    final row = await _client
        .from(_paymentsTable)
        .update(data)
        .eq('id', id)
        .select(_paymentSelect)
        .single();
    return _mapPayment(row);
  }
}
