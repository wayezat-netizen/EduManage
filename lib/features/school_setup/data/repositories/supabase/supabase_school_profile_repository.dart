import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../domain/entities/school_profile.dart';
import '../../../domain/repositories/school_profile_repository.dart';

class SupabaseSchoolProfileRepository implements SchoolProfileRepository {
  SupabaseSchoolProfileRepository(this._client);
  final SupabaseClient _client;

  @override
  Future<SchoolProfile> getProfile() async {
    final school = await _client.from('schools').select().limit(1).single();

    final studentsCount = await _client
        .from('students')
        .count(CountOption.exact);
    final staffCount = await _client.from('staff').count(CountOption.exact);
    final classesCount = await _client.from('classes').count(CountOption.exact);
    final subjectsCount = await _client
        .from('subjects')
        .count(CountOption.exact);

    return SchoolProfile(
      id: school['id'] as String,
      name: school['name'] as String,
      principal: school['principal'] as String?,
      phone: school['phone'] as String?,
      email: school['email'] as String?,
      address: school['address'] as String?,
      academicYear: school['academic_year'] as String?,
      totalStudents: studentsCount,
      totalStaff: staffCount,
      totalClasses: classesCount,
      totalSubjects: subjectsCount,
    );
  }

  @override
  Future<void> updateProfile({
    required String name,
    String? principal,
    String? phone,
    String? email,
    String? address,
  }) async {
    final school = await _client.from('schools').select('id').limit(1).single();
    await _client
        .from('schools')
        .update({
          'name': name,
          'principal': principal,
          'phone': phone,
          'email': email,
          'address': address,
        })
        .eq('id', school['id']);
  }
}
