import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/school_profile.dart';
import '../../domain/repositories/school_profile_repository.dart';

/// Temporary offline mock — returns static data instead of hitting Supabase.
class MockSchoolProfileRepository implements SchoolProfileRepository {
  @override
  Future<SchoolProfile> getProfile() async {
    await Future.delayed(const Duration(milliseconds: 300));
    return SchoolProfile(
      id: 'local-school-1',
      name: 'EduManage Demo School',
      totalStudents: 0,
      totalStaff: 0,
      totalClasses: 0,
      totalSubjects: 0,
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
    await Future.delayed(const Duration(milliseconds: 300));
    // No-op in offline mode — nothing to persist to.
  }
}

final schoolProfileRepositoryProvider = Provider<SchoolProfileRepository>((
  ref,
) {
  return MockSchoolProfileRepository();
});

final schoolProfileProvider = FutureProvider.autoDispose<SchoolProfile>((
  ref,
) async {
  final repo = ref.watch(schoolProfileRepositoryProvider);
  return repo.getProfile();
});
