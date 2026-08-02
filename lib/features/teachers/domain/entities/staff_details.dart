/// Domain value objects for the repeatable / grouped sub-sections of a Staff
/// record, mirroring the reference site's "Add New Teacher" form structure
/// (audit §2): Qualification 1–3, Experience 1–3, Reference 1–3, and the
/// Present/Permanent Address blocks.
///
/// Pure Dart: no Flutter, no Supabase. These are structural field holders — the
/// data wiring (DTO columns / child tables) is added when the Teachers data
/// layer is built out; for now they let the entity + form carry every audited
/// field.
library;

import 'package:freezed_annotation/freezed_annotation.dart';

part 'staff_details.freezed.dart';

/// One row of the repeatable "Qualification 1–3" block.
@freezed
class Qualification with _$Qualification {
  const factory Qualification({
    String? institute,
    String? examPassed,
    String? yearSession,

    /// Public URL of the uploaded degree/certificate scan (PDF or image),
    /// stored in the `documents` Supabase Storage bucket.
    String? documentUrl,
  }) = _Qualification;
}

/// One row of the repeatable "Experience 1–3" block.
@freezed
class Experience with _$Experience {
  const factory Experience({
    String? organization,
    String? position,
    String? period,
  }) = _Experience;
}

/// One row of the repeatable "Reference 1–3" block.
@freezed
class StaffReference with _$StaffReference {
  const factory StaffReference({
    String? name,
    String? designation,
    String? institute,
    String? email,
  }) = _StaffReference;
}

/// A "Present & Permanent Address" block. The reference site captures both a
/// present and a permanent address with the same sub-fields.
@freezed
class StaffAddress with _$StaffAddress {
  const factory StaffAddress({
    String? address,
    String? town,
    String? city,
    String? state,
    String? postalCode,
    String? phone,
    String? mobile,
    String? country,
  }) = _StaffAddress;
}