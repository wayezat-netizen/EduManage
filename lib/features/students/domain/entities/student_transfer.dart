/// Domain entity — a student branch transfer (audit §B.2 "Transferred (IN/OUT)",
/// mirroring the staff transfer pattern). Transfer-OUT is initiated for an
/// existing student (they leave for another branch); Transfer-IN is finalised
/// with an "Add" action that creates the student here.
///
/// Pure Dart: no Flutter, no Supabase.
library;

import 'package:freezed_annotation/freezed_annotation.dart';

part 'student_transfer.freezed.dart';

class TransferDirection {
  const TransferDirection._();
  static const inbound = 'in';
  static const outbound = 'out';
}

@freezed
class StudentTransfer with _$StudentTransfer {
  const factory StudentTransfer({
    required String id,
    String? studentId,
    required String studentName,
    required String direction,
    required String branchName,
    required DateTime transferDate,
    String? className,
    String? notes,

    /// Transfer-IN only: false until the "Add" action finalises it.
    @Default(true) bool finalized,
  }) = _StudentTransfer;
}
