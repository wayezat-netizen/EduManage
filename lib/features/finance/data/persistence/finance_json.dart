/// Hand-written JSON mappers for the Finance entities that the Hive-backed
/// offline repositories persist. Covers the full domain entities (including the
/// challan installment columns the Supabase DTO omits, and the fee-plan /
/// scholarship enums). Kept in the data layer alongside the existing DTO
/// mappers.
library;

import '../../domain/entities/fee_challan.dart';
import '../../domain/entities/fee_plan.dart';
import '../../domain/entities/scholarship.dart';

String? _iso(DateTime? d) => d?.toIso8601String();
DateTime? _date(Object? v) => v == null ? null : DateTime.parse(v as String);

// ── FeeChallan ───────────────────────────────────────────────────────────────

Map<String, dynamic> challanToJson(FeeChallan c) => {
  'id': c.id,
  'schoolId': c.schoolId,
  'studentId': c.studentId,
  'studentName': c.studentName,
  'className': c.className,
  'title': c.title,
  'amount': c.amount,
  'issueDate': _iso(c.issueDate),
  'dueDate': _iso(c.dueDate),
  'status': c.status,
  'paidDate': _iso(c.paidDate),
  'challanNo': c.challanNo,
  'installmentNumber': c.installmentNumber,
};

FeeChallan challanFromJson(Map<String, dynamic> j) => FeeChallan(
  id: j['id'] as String,
  schoolId: j['schoolId'] as String,
  studentId: j['studentId'] as String,
  studentName: j['studentName'] as String,
  className: j['className'] as String,
  title: j['title'] as String,
  amount: (j['amount'] as num).toDouble(),
  issueDate: _date(j['issueDate'])!,
  dueDate: _date(j['dueDate'])!,
  status: j['status'] as String,
  paidDate: _date(j['paidDate']),
  challanNo: j['challanNo'] as String?,
  installmentNumber: j['installmentNumber'] as int?,
);

// ── FeePlan ──────────────────────────────────────────────────────────────────

Map<String, dynamic> feePlanToJson(FeePlan p) => {
  'id': p.id,
  'schoolId': p.schoolId,
  'scope': p.scope.name,
  'className': p.className,
  'classId': p.classId,
  'studentId': p.studentId,
  'studentName': p.studentName,
  'admission': p.admission,
  'annual': p.annual,
  'security': p.security,
  'tuition': p.tuition,
  'lab': p.lab,
  'sport': p.sport,
  'exam': p.exam,
  'other': p.other,
  'lateFee': p.lateFee,
  'increaseFeePercent': p.increaseFeePercent,
  'installments': p.installments,
};

FeePlan feePlanFromJson(Map<String, dynamic> j) => FeePlan(
  id: j['id'] as String,
  schoolId: j['schoolId'] as String,
  scope: PlanScope.values.firstWhere(
    (s) => s.name == j['scope'],
    orElse: () => PlanScope.classPlan,
  ),
  className: j['className'] as String,
  classId: j['classId'] as String?,
  studentId: j['studentId'] as String?,
  studentName: j['studentName'] as String?,
  admission: (j['admission'] as num?)?.toDouble() ?? 0,
  annual: (j['annual'] as num?)?.toDouble() ?? 0,
  security: (j['security'] as num?)?.toDouble() ?? 0,
  tuition: (j['tuition'] as num?)?.toDouble() ?? 0,
  lab: (j['lab'] as num?)?.toDouble() ?? 0,
  sport: (j['sport'] as num?)?.toDouble() ?? 0,
  exam: (j['exam'] as num?)?.toDouble() ?? 0,
  other: (j['other'] as num?)?.toDouble() ?? 0,
  lateFee: (j['lateFee'] as num?)?.toDouble() ?? 0,
  increaseFeePercent: (j['increaseFeePercent'] as num?)?.toDouble(),
  installments: j['installments'] as int?,
);

// ── Scholarship ──────────────────────────────────────────────────────────────

Map<String, dynamic> scholarshipToJson(Scholarship s) => {
  'id': s.id,
  'schoolId': s.schoolId,
  'studentId': s.studentId,
  'studentName': s.studentName,
  'className': s.className,
  'type': s.type.name,
  'scope': s.scope.name,
  'percentage': s.percentage,
  'amount': s.amount,
  'status': s.status,
  'awardedDate': _iso(s.awardedDate),
};

Scholarship scholarshipFromJson(Map<String, dynamic> j) => Scholarship(
  id: j['id'] as String,
  schoolId: j['schoolId'] as String,
  studentId: j['studentId'] as String,
  studentName: j['studentName'] as String,
  className: j['className'] as String,
  type: ScholarshipType.values.firstWhere(
    (t) => t.name == j['type'],
    orElse: () => ScholarshipType.other,
  ),
  scope: ScholarshipScope.values.firstWhere(
    (sc) => sc.name == j['scope'],
    orElse: () => ScholarshipScope.tuitionOnly,
  ),
  percentage: (j['percentage'] as num?)?.toDouble(),
  amount: (j['amount'] as num?)?.toDouble(),
  status: j['status'] as String,
  awardedDate: _date(j['awardedDate'])!,
);
