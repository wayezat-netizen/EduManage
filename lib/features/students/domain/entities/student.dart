/// Domain entity — a student record. Field set follows audit §B.2 (Student
/// Detail + Registration/Admission): identity, academic placement, entry-test /
/// admission data, embedded parent/guardian fields (the reference site has NO
/// separate Parent entity — guardian data lives on the student, audit Part C),
/// an embedded address block, mock login state (never a plaintext password —
/// audit Part E #2), and lifecycle status with its reason/graduation metadata.
///
/// Pure Dart: no Flutter, no Supabase. [fullName] stays the canonical display
/// name (it matches the shared roster's `studentName`); [firstName]/[lastName]
/// are the split-capture fields from the admission form.
library;

import 'package:freezed_annotation/freezed_annotation.dart';

part 'student.freezed.dart';

/// The present-address block embedded on a [Student] (audit §B.2).
@freezed
class StudentAddress with _$StudentAddress {
  const factory StudentAddress({
    String? line,
    String? town,
    String? city,
    String? state,
    String? postalCode,
    String? phone,
    String? mobile,
    String? country,
  }) = _StudentAddress;
}

@freezed
class Student with _$Student {
  const Student._();

  const factory Student({
    required String id,
    // ── Identity (audit §B.2) ──────────────────────────────────────────────
    required String fullName,
    String? firstName,
    String? lastName,
    String? bFormCnic,
    String? nationality,
    String? email,
    String? gender,
    DateTime? dateOfBirth,
    // ── Academic placement ─────────────────────────────────────────────────
    String? rollNumber,
    String? registrationNumber,
    String? classId,
    String? className,
    String? sectionId,
    String? sectionName,
    // ── Admission / entry test ─────────────────────────────────────────────
    DateTime? admissionDate,
    DateTime? entryTestDate,

    /// PASS / FAIL.
    String? entryTestResult,
    double? marksPercent,
    @Default(false) bool hasScholarship,
    @Default(false) bool isHostelStudent,
    // ── Parent / guardian (embedded — audit §B.2, Part C) ──────────────────
    String? fatherName,
    String? fatherCnic,
    String? fatherJob,
    String? motherName,
    String? motherJob,
    String? guardianPhone,
    // ── Address block ──────────────────────────────────────────────────────
    StudentAddress? address,
    // ── Login (mock only — no plaintext password ever; audit Part E #2) ────
    String? username,
    @Default(false) bool credentialSet,
    // ── Lifecycle ──────────────────────────────────────────────────────────
    required String status,

    /// Free-text reason captured on Expel/Left (audit §B.2).
    String? expulsionReason,
    String? freezeReason,
    DateTime? freezeDate,
    int? graduationYear,

    /// Legacy exam-history note (Old Student Registration, audit §B.8).
    String? legacyHistoryNote,
  }) = _Student;

  /// Convenience display name — [fullName] is canonical, but fall back to the
  /// split fields if a record only carries those.
  String get displayName {
    if (fullName.trim().isNotEmpty) return fullName;
    return [firstName, lastName].whereType<String>().join(' ').trim();
  }
}
