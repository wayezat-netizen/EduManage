/// Domain entity — a Stage-1 admission Registration (audit §B.2 "Admission
/// pipeline — two stages"). A registration is captured first (B-Form, names,
/// section/class, entry-test date); it then sits in the Admission queue until an
/// admin Approves it (which creates the actual [Student]), Rejects, or asks to
/// Reconsider. Registration carries NO fee/payment/file-upload at capture time.
///
/// Pure Dart: no Flutter, no Supabase.
library;

import 'package:freezed_annotation/freezed_annotation.dart';

part 'registration.freezed.dart';

/// Admission-queue status (audit §B.2). Approved registrations become students.
class RegistrationStatus {
  const RegistrationStatus._();
  static const pending = 'pending';
  static const approved = 'approved';
  static const rejected = 'rejected';
  static const reconsider = 'reconsider';
}

@freezed
class Registration with _$Registration {
  const factory Registration({
    required String id,
    required String schoolId,
    required String bFormCnic,
    required String firstName,
    required String lastName,
    String? nationality,
    String? gender,
    DateTime? dateOfBirth,
    String? email,
    String? fatherName,
    String? fatherCnic,
    String? sectionId,
    String? sectionName,
    String? classId,
    String? className,
    String? address,
    DateTime? entryTestDate,
    required String status,
    String? rejectionReason,
    required DateTime createdDate,
  }) = _Registration;
}
