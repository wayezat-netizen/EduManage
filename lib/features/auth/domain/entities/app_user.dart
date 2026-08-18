/// Domain entity — the authenticated user + their tenant/role.
///
/// Pure Dart: no Flutter, no Supabase. This is what the rest of the app reasons
/// about. The `school_id` and `role` come from the JWT claims / `profiles` row.
library;

import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../../core/constants/app_constants.dart';

part 'app_user.freezed.dart';

@freezed
class AppUser with _$AppUser {
  const factory AppUser({
    required String id,
    required String schoolId,
    required String fullName,
    required String email,
    required AppRole role,
    String? avatarUrl,
    String? studentId,
    @Default(false) bool needsPasswordChange,
  }) = _AppUser;
}
