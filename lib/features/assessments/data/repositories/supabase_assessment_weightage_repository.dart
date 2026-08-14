library;

import 'package:fpdart/fpdart.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/network/guard.dart';
import '../../domain/entities/assessment_weightage.dart';
import '../../domain/repositories/assessment_weightage_repository.dart';

class SupabaseAssessmentWeightageRepository
    implements AssessmentWeightageRepository {
  SupabaseAssessmentWeightageRepository(this._client);
  final SupabaseClient _client;

  AssessmentWeightage _map(Map<String, dynamic> row) => AssessmentWeightage(
    quizzes: (row['quizzes_weight'] as num).toDouble(),
    assignments: (row['assignments_weight'] as num).toDouble(),
    terms: (row['terms_weight'] as num).toDouble(),
    updatedAt: DateTime.parse(row['updated_at'] as String),
  );

  Future<String> _schoolId() async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) throw StateError('Sign in to manage weightages.');
    final profile = await _client
        .from('profiles')
        .select('school_id')
        .eq('id', userId)
        .single();
    return profile['school_id'] as String;
  }

  @override
  Future<Either<Failure, AssessmentWeightage>> fetch() => guard(() async {
    final schoolId = await _schoolId();
    final row = await _client
        .from('assessment_weightages')
        .select()
        .eq('school_id', schoolId)
        .maybeSingle();
    return row == null ? AssessmentWeightage.defaults() : _map(row);
  });

  @override
  Future<Either<Failure, AssessmentWeightage>> save(
    AssessmentWeightage value,
  ) => guard(() async {
    if (!value.isValid) {
      throw StateError(
        'Quiz, assignment, and term weightages must total 100%.',
      );
    }
    if (value.quizzes < 0 || value.assignments < 0 || value.terms < 0) {
      throw StateError('Weightages cannot be negative.');
    }
    final row = await _client
        .from('assessment_weightages')
        .upsert({
          'school_id': await _schoolId(),
          'quizzes_weight': value.quizzes,
          'assignments_weight': value.assignments,
          'terms_weight': value.terms,
          'updated_at': DateTime.now().toIso8601String(),
        }, onConflict: 'school_id')
        .select()
        .single();
    return _map(row);
  });
}
