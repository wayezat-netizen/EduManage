/// Raw Supabase reads/writes for fee_plans. Class-scope plans join `classes`
/// directly (fee_plans.class_id); student-scope plans join `students`, which
/// in turn joins `classes` via students.class_id — same join chain used by
/// FeeChallanRemoteDataSource. No Either/Failure wrapping here — that's the
/// repository's job.
library;

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/entities/fee_plan.dart';

class FeePlanRemoteDataSource {
  FeePlanRemoteDataSource(this._client);
  final SupabaseClient _client;

  static const _select =
      '*, classes(name), students(full_name, classes(name))';

  Future<String> getSchoolId() async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) throw StateError('No authenticated user found.');
    final rows = await _client
        .from('profiles')
        .select('school_id')
        .eq('id', userId)
        .limit(1);
    if (rows.isEmpty) throw StateError('User profile not found.');
    return rows.first['school_id'] as String;
  }

  FeePlan _mapPlan(Map<String, dynamic> r) {
    final classJoin = r['classes'] as Map<String, dynamic>?;
    final studentJoin = r['students'] as Map<String, dynamic>?;
    final studentClassJoin = studentJoin?['classes'] as Map<String, dynamic>?;
    final scope = r['scope'] == 'studentPlan'
        ? PlanScope.studentPlan
        : PlanScope.classPlan;
    final resolvedClassName = scope == PlanScope.classPlan
        ? (classJoin?['name'] as String? ?? '')
        : (studentClassJoin?['name'] as String? ?? '');
    return FeePlan(
      id: r['id'] as String,
      schoolId: r['school_id'] as String,
      scope: scope,
      className: resolvedClassName,
      classId: r['class_id'] as String?,
      studentId: r['student_id'] as String?,
      studentName: studentJoin?['full_name'] as String?,
      admission: (r['admission'] as num?)?.toDouble() ?? 0,
      annual: (r['annual'] as num?)?.toDouble() ?? 0,
      security: (r['security'] as num?)?.toDouble() ?? 0,
      tuition: (r['tuition'] as num?)?.toDouble() ?? 0,
      lab: (r['lab'] as num?)?.toDouble() ?? 0,
      sport: (r['sport'] as num?)?.toDouble() ?? 0,
      exam: (r['exam'] as num?)?.toDouble() ?? 0,
      other: (r['other'] as num?)?.toDouble() ?? 0,
      lateFee: (r['late_fee'] as num?)?.toDouble() ?? 0,
      increaseFeePercent: (r['increase_fee_percent'] as num?)?.toDouble(),
      installments: r['installments'] as int?,
    );
  }

  Future<List<FeePlan>> fetchClassPlans() async {
    final rows = await _client
        .from('fee_plans')
        .select(_select)
        .eq('scope', 'classPlan')
        .order('created_at', ascending: false);
    return rows.map<FeePlan>(_mapPlan).toList();
  }

  Future<List<FeePlan>> fetchStudentPlans() async {
    final rows = await _client
        .from('fee_plans')
        .select(_select)
        .eq('scope', 'studentPlan')
        .order('created_at', ascending: false);
    return rows.map<FeePlan>(_mapPlan).toList();
  }

  Map<String, dynamic> _toRow(FeePlan plan, String schoolId) => {
    'school_id': schoolId,
    'scope': plan.scope.name,
    'class_id': plan.classId,
    'student_id': plan.studentId,
    'admission': plan.admission,
    'annual': plan.annual,
    'security': plan.security,
    'tuition': plan.tuition,
    'lab': plan.lab,
    'sport': plan.sport,
    'exam': plan.exam,
    'other': plan.other,
    'late_fee': plan.lateFee,
    'increase_fee_percent': plan.increaseFeePercent,
    'installments': plan.installments,
  };

  Future<FeePlan> insertPlan(FeePlan plan) async {
    final schoolId = await getSchoolId();
    final row = await _client
        .from('fee_plans')
        .insert(_toRow(plan, schoolId))
        .select(_select)
        .single();
    return _mapPlan(row);
  }

  Future<FeePlan> updatePlan(FeePlan plan) async {
    final schoolId = await getSchoolId();
    final row = await _client
        .from('fee_plans')
        .update(_toRow(plan, schoolId))
        .eq('id', plan.id)
        .select(_select)
        .single();
    return _mapPlan(row);
  }

  Future<void> deletePlan(String id) async {
    await _client.from('fee_plans').delete().eq('id', id);
  }
}
