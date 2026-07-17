import '../entities/school_profile.dart';

abstract class SchoolProfileRepository {
  Future<SchoolProfile> getProfile();
  Future<void> updateProfile({
    required String name,
    String? principal,
    String? phone,
    String? email,
    String? address,
  });
}
