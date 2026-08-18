/// Raw Supabase reads/writes for fee_challans + fee_payments.
/// No Either/Failure wrapping here — that's the repository's job.
library;

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/entities/fee_challan.dart';
import '../../domain/entities/fee_payment.dart';

class FeeChallanRemoteDataSource {
  FeeChallanRemoteDataSource(this._client);
  final SupabaseClient _client;

  static const _challanSelect =
      '*, students(full_name, roll_no, class_id, classes(name))';

  FeeChallan _mapChallan(Map<String, dynamic> r) {
    final student = r['students'] as Map<String, dynamic>?;
    final klass = student?['classes'] as Map<String, dynamic>?;
    return FeeChallan(
      id: r['id'],
      schoolId: r['school_id'],
      studentId: r['student_id'],
      studentName: student?['full_name'] ?? '',
      className: klass?['name'] ?? '',
      title: r['title'],
      amount: (r['amount'] as num).toDouble(),
      issueDate: DateTime.parse(r['issue_date']),
      dueDate: DateTime.parse(r['due_date']),
      status: r['status'],
      paidDate: r['paid_date'] == null ? null : DateTime.parse(r['paid_date']),
      challanNo: r['challan_no'],
      installmentNumber: r['installment_number'],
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
    return FeePayment(
      id: r['id'],
      schoolId: r['school_id'],
      challanId: r['challan_id'],
      studentId: r['student_id'],
      studentName: student?['full_name'] ?? '',
      className: klass?['name'] ?? '',
      amount: (r['amount'] as num).toDouble(),
      paidDate: DateTime.parse(r['paid_date']),
      method: r['method'],
      receiptNo: r['receipt_no'] ?? r['id'].toString().substring(0, 8),
      note: r['note'],
      proofImageUrl: r['proof_image_url'],
      verificationStatus: r['verification_status'] ?? 'verified',
      verifiedBy: r['verified_by'],
      verifiedAt: r['verified_at'] == null ? null : DateTime.parse(r['verified_at']),
      rejectionReason: r['rejection_reason'],
      balanceAfter: (r['balance_after'] as num?)?.toDouble() ?? 0,
      proofImageUrl: r['proof_image_url'],
      // Rows written before verification existed carry no status; the entity's
      // own default ('verified') is the right reading for those.
      verificationStatus: r['verification_status'] ?? 'verified',
      verifiedBy: r['verified_by'],
      verifiedAt: r['verified_at'] == null
          ? null
          : DateTime.parse(r['verified_at']),
      rejectionReason: r['rejection_reason'],
    );
  }

  // ── reads ──────────────────────────────────────────────────
  Future<List<FeeChallan>> fetchChallans() async {
    final rows = await _client
        .from('fee_challans')
        .select(_challanSelect)
        .order('issue_date', ascending: false);
    return rows.map<FeeChallan>(_mapChallan).toList();
  }

  Future<List<FeePayment>> fetchPayments() async {
    final rows = await _client
        .from('payments')
        .select('*, students(full_name, class_id, classes(name))')
        .order('paid_date', ascending: false);
    return rows.map<FeePayment>(_mapPayment).toList();
  }

  /// [sectionName] is a SECTION name (e.g. "10-A"), not a grade name — each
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

  // ── writes ─────────────────────────────────────────────────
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
    final result = await _client.rpc(
      'record_fee_payment',
      params: {
        'p_challan_id': challanId,
        'p_student_id': studentId,
        'p_school_id': schoolId,
        'p_amount': amount,
        'p_method': method,
        'p_note': note,
        'p_paid_date': (paidDate ?? DateTime.now()).toIso8601String(),
        'p_proof_image_url': proofImageUrl,
      },
    );
    // The RPC returns the new fee_payments row as jsonb.
    return _mapPayment(Map<String, dynamic>.from(result as Map));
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
        .from('fee_payments')
        .update(data)
        .eq('id', id)
        .select('*, students(full_name, class_id, classes(name))')
        .single();
    return _mapPayment(row);
  }
}
