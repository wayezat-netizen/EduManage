/// Data Transfer Object for a `staff` row + its mapper. The DTO knows JSON;
/// the domain [Staff] does not.
library;

import 'package:freezed_annotation/freezed_annotation.dart';

import '../../domain/entities/staff.dart';

part 'staff_dto.freezed.dart';
part 'staff_dto.g.dart';

@freezed
class StaffDto with _$StaffDto {
  const StaffDto._();

  const factory StaffDto({
    required String id,
    @JsonKey(name: 'school_id') required String schoolId,
    @JsonKey(name: 'full_name') required String fullName,
    required String post,
    required String privilege,
    required String status,
    @JsonKey(name: 'profile_id') String? profileId,
    String? email,
    String? phone,
    String? gender,
    String? qualification,
    @JsonKey(name: 'experience_years') int? experienceYears,
    @JsonKey(name: 'joining_date') String? joiningDate,
    @JsonKey(name: 'avatar_url') String? avatarUrl,
  }) = _StaffDto;

  factory StaffDto.fromJson(Map<String, dynamic> json) =>
      _$StaffDtoFromJson(json);

  Staff toEntity() => Staff(
    id: id,
    schoolId: schoolId,
    fullName: fullName,
    post: post,
    privilege: privilege,
    status: status,
    profileId: profileId,
    email: email,
    phone: phone,
    gender: gender,
    qualification: qualification,
    experienceYears: experienceYears,
    joiningDate: joiningDate == null ? null : DateTime.tryParse(joiningDate!),
    pictureUrl: avatarUrl,
  );
}