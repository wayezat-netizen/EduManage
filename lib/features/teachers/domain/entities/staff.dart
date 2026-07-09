/// Domain entity — a staff member (teacher or any other post).
///
/// Pure Dart: no Flutter, no Supabase. `post` is an extensible job title (not
/// limited to Teacher/Admin/VP) and `privilege` is a separate admin-access axis
/// — the two locked-in decisions from the audit (plan §2, §3). A staff member's
/// LOGIN account lives in `profiles` (linked via [profileId]); credentials are
/// never modelled here.
library;

import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../../core/constants/app_constants.dart';

part 'staff.freezed.dart';

@freezed
class Staff with _$Staff {
  const Staff._();

  const factory Staff({
    required String id,
    required String schoolId,
    required String fullName,
    required String post,
    @Default(StaffPrivilege.none) String privilege,
    @Default(StaffStatus.active) String status,
    String? profileId,
    String? email,
    String? phone,
    String? gender,
    String? qualification,
    int? experienceYears,
    DateTime? joiningDate,
  }) = _Staff;

  bool get isActive => status == StaffStatus.active;
  bool get hasAdminPrivilege => privilege == StaffPrivilege.admin;

  /// True once a login account has been provisioned (Edge Function).
  bool get hasLoginAccount => profileId != null;
}
