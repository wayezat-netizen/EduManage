import 'package:freezed_annotation/freezed_annotation.dart';

part 'school_profile.freezed.dart';

@freezed
class SchoolProfile with _$SchoolProfile {
  const factory SchoolProfile({
    required String id,
    required String name,
    String? principal,
    String? phone,
    String? email,
    String? address,
    String? academicYear,
    required int totalStudents,
    required int totalStaff,
    required int totalClasses,
    required int totalSubjects,
  }) = _SchoolProfile;
}
