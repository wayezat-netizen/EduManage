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
import 'staff_details.dart';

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
    // ---- Add New Teacher fields (audit §2) -----------------------------------
    // All optional so existing construction sites (DTO mapper, mocks) keep
    // compiling; these are the structural fields the reference "Add New Teacher"
    // form captures. NOTE: the reference site's plaintext login username/password
    // fields are deliberately NOT modelled here — login provisioning is an Edge
    // Function and credentials are hashed (plan §1, §2).
    String? idCardNumber,
    String? firstName,
    String? lastName,

    /// "Staff registration is not allowed without NOC!" — required checkbox.
    @Default(false) bool nocConfirmed,

    /// ~30-option Teacher Subject list; includes the CLASS TEACHER / ASSISTANT
    /// TEACHER pseudo-subjects (see [TeacherSubjectOptions]).
    String? teacherSubject,
    String? nationality,
    String? maritalStatus,
    DateTime? dateOfBirth,
    String? comments,
    String? pictureUrl,

    /// The school the staff member belongs to (display name for the detail
    /// view's "School" row). The tenant key is [schoolId]; this is the label.
    String? schoolName,

    /// The class this staff member is class teacher of, if any (detail view's
    /// "Class Teacher" row). Distinct from the CLASS TEACHER pseudo-subject.
    String? classTeacherOf,
    // ---- Site login (reference "Teacher Site Authentication Detail", audit §2)
    // Phase-1 MOCK ONLY: the reference site shows a plaintext username/password
    // on the detail screen, and the Edit form sets them. These live on the
    // in-memory entity purely for parity while on mock data. When the Supabase
    // backend lands, [username] moves to `profiles` and the password is hashed
    // via the invite/provision Edge Function — [password] is NEVER persisted
    // in plaintext and is dropped from the DTO (plan §1/§2).
    String? username,
    String? password,
    // Compensation block.
    double? previousPackage,
    double? basicSalary,
    String? remarks,
    // Present & Permanent Address blocks.
    StaffAddress? presentAddress,
    StaffAddress? permanentAddress,
    // Repeatable blocks: Qualification 1–3, Experience 1–3, Reference 1–3.
    @Default(<Qualification>[]) List<Qualification> qualifications,
    @Default(<Experience>[]) List<Experience> experiences,
    @Default(<StaffReference>[]) List<StaffReference> references,
  }) = _Staff;

  bool get isActive => status == StaffStatus.active;
  bool get hasAdminPrivilege =>
      StaffPrivilege.administratorValues.contains(privilege);

  /// True once a login account has been provisioned (Edge Function).
  bool get hasLoginAccount => profileId != null;
}
