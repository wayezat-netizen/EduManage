/// Domain entity — a scholarship awarded to a student. Two-step workflow per
/// audit §B.4: awarded (as [ScholarshipStatus.pending]) then approved/rejected.
///
/// A scholarship is either a [percentage] discount or a flat [amount] — the two
/// are mutually exclusive (audit: "Award Scholarship By Amount" is a separate
/// flat-discount option). [scope] never includes exam fee — the reference site
/// confirmed Exam Fee is never a scholarship target.
///
/// Pure Dart: no Flutter, no Supabase.
library;

import 'package:freezed_annotation/freezed_annotation.dart';

part 'scholarship.freezed.dart';

/// The seven award categories (audit §B.4 exact list). "Merit Based" is a label
/// only — the reference site ties no score threshold to it.
enum ScholarshipType {
  sibling,
  needBased,
  staff,
  hafizQuran,
  meritBased,
  other,
  sportBased,
}

/// Which fee categories a scholarship discounts (audit §B.4 "Scholarship On").
/// Exam fee is deliberately absent — never a valid target.
enum ScholarshipScope { tuitionOnly, admissionOnly, both }

extension ScholarshipTypeLabel on ScholarshipType {
  String get label => switch (this) {
        ScholarshipType.sibling => 'Sibling',
        ScholarshipType.needBased => 'Need Based',
        ScholarshipType.staff => 'Staff',
        ScholarshipType.hafizQuran => 'Hafiz Quran',
        ScholarshipType.meritBased => 'Merit Based',
        ScholarshipType.other => 'Other',
        ScholarshipType.sportBased => 'Sport Based',
      };
}

extension ScholarshipScopeLabel on ScholarshipScope {
  String get label => switch (this) {
        ScholarshipScope.tuitionOnly => 'Tuition Only',
        ScholarshipScope.admissionOnly => 'Admission Only',
        ScholarshipScope.both => 'Both',
      };
}

@freezed
class Scholarship with _$Scholarship {
  const Scholarship._();

  const factory Scholarship({
    required String id,
    required String schoolId,
    required String studentId,
    required String studentName,
    required String className,
    required ScholarshipType type,
    required ScholarshipScope scope,
    /// Percentage discount (0..100). Mutually exclusive with [amount].
    double? percentage,
    /// Flat discount amount. Mutually exclusive with [percentage].
    double? amount,
    required String status,
    required DateTime awardedDate,
  }) = _Scholarship;

  /// True when this award is a flat amount rather than a percentage.
  bool get isFlatAmount => amount != null;

  /// Human-readable award value, e.g. `25%` or `Rs 5,000` — formatting of the
  /// money case is left to the UI; this returns the raw percent form only.
  String get percentLabel =>
      percentage == null ? '—' : '${percentage!.toStringAsFixed(0)}%';
}
