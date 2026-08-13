/// Raw Supabase reads/writes for scholarships. Joins students -> classes
/// (same chain as fee_plans) to resolve studentName/className, since the
/// scholarships table itself only stores student_id.
library;

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/entities/scholarship.dart';

class ScholarshipRemoteDataSource {
  ScholarshipRemoteDataSource(this._client);
  final SupabaseClient _client;

  static const _select = '*, students(full_name, classes(name))';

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

  ScholarshipType _parseType(String v) => ScholarshipType.values.firstWhere(
    (t) => t.name == v,
    orElse: () => ScholarshipType.other,
  );

  ScholarshipScope _parseScope(String v) =>
      ScholarshipScope.values.firstWhere(
        (s) => s.name == v,
        orElse: () => ScholarshipScope.tuitionOnly,
      );

  Scholarship _mapScholarship(Map<String, dynamic> r) {
    final studentJoin = r['students'] as Map<String, dynamic>?;
    final classJoin = studentJoin?['classes'] as Map<String, dynamic>?;
    return Scholarship(
      id: r['id'] as String,
      schoolId: r['school_id'] as String,
      studentId: r['student_id'] as String,
      studentName: studentJoin?['full_name'] as String? ?? '',
      className: classJoin?['name'] as String? ?? '',
      type: _parseType(r['type'] as String),
      scope: _parseScope(r['scope'] as String),
      percentage: (r['percentage'] as num?)?.toDouble(),
      amount: (r['amount'] as num?)?.toDouble(),
      status: r['status'] as String,
      awardedDate: DateTime.parse(r['awarded_date'] as String),
    );
  }

  Future<List<Scholarship>> fetchScholarships() async {
    final rows = await _client
        .from('scholarships')
        .select(_select)
        .order('awarded_date', ascending: false);
    return rows.map<Scholarship>(_mapScholarship).toList();
  }

  Future<Scholarship> award(Scholarship s) async {
    final schoolId = await getSchoolId();
    final row = await _client
        .from('scholarships')
        .insert({
          'school_id': schoolId,
          'student_id': s.studentId,
          'type': s.type.name,
          'scope': s.scope.name,
          'percentage': s.percentage,
          'amount': s.amount,
          'status': s.status,
          'awarded_date': s.awardedDate.toIso8601String().substring(0, 10),
        })
        .select(_select)
        .single();
    return _mapScholarship(row);
  }

  Future<Scholarship> updateStatus(String id, String status) async {
    final row = await _client
        .from('scholarships')
        .update({'status': status})
        .eq('id', id)
        .select(_select)
        .single();
    return _mapScholarship(row);
  }
}
