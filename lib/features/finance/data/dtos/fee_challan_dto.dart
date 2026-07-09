/// Data Transfer Object for a `fee_challans` row + its mapper to the domain
/// entity. The DTO knows JSON; the domain [FeeChallan] does not.
///
/// `student_name` / `class_name` are read-only denormalized fields the query
/// selects via a join (`students(full_name, class_sections(name))`); they are
/// never written back.
library;

import 'package:freezed_annotation/freezed_annotation.dart';

import '../../domain/entities/fee_challan.dart';

part 'fee_challan_dto.freezed.dart';
part 'fee_challan_dto.g.dart';

@freezed
class FeeChallanDto with _$FeeChallanDto {
  const FeeChallanDto._();

  const factory FeeChallanDto({
    required String id,
    @JsonKey(name: 'school_id') required String schoolId,
    @JsonKey(name: 'student_id') required String studentId,
    @JsonKey(name: 'student_name') String? studentName,
    @JsonKey(name: 'class_name') String? className,
    required String title,
    required num amount,
    @JsonKey(name: 'issue_date') required DateTime issueDate,
    @JsonKey(name: 'due_date') required DateTime dueDate,
    required String status,
    @JsonKey(name: 'paid_date') DateTime? paidDate,
  }) = _FeeChallanDto;

  factory FeeChallanDto.fromJson(Map<String, dynamic> json) =>
      _$FeeChallanDtoFromJson(json);

  FeeChallan toEntity() => FeeChallan(
        id: id,
        schoolId: schoolId,
        studentId: studentId,
        studentName: studentName ?? '—',
        className: className ?? '—',
        title: title,
        amount: amount.toDouble(),
        issueDate: issueDate,
        dueDate: dueDate,
        status: status,
        paidDate: paidDate,
      );
}
