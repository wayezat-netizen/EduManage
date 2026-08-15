/// Data Transfer Object for a `profiles` row + its mapper to the domain entity.
library;

import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../../core/constants/app_constants.dart';
import '../../domain/entities/app_user.dart';

part 'app_user_dto.freezed.dart';
part 'app_user_dto.g.dart';

@freezed
class AppUserDto with _$AppUserDto {
  const AppUserDto._();

  const factory AppUserDto({
    required String id,
    @JsonKey(name: 'school_id') required String schoolId,
    @JsonKey(name: 'full_name') required String fullName,
    required String email,
    required String role,
    @JsonKey(name: 'avatar_url') String? avatarUrl,
    @JsonKey(name: 'student_id') String? studentId,   // <-- naya
    @JsonKey(name: 'needs_password_change') @Default(false)
    bool needsPasswordChange,
  }) = _AppUserDto;

  factory AppUserDto.fromJson(Map<String, dynamic> json) =>
      _$AppUserDtoFromJson(json);

  AppUser toEntity() => AppUser(
    id: id,
    schoolId: schoolId,
    fullName: fullName,
    email: email,
    role: AppRole.fromValue(role),
    avatarUrl: avatarUrl,
    studentId: studentId,   // <-- naya
    needsPasswordChange: needsPasswordChange,
  );
}
