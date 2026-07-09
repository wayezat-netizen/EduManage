// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'fee_challan_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$FeeChallanDtoImpl _$$FeeChallanDtoImplFromJson(Map<String, dynamic> json) =>
    _$FeeChallanDtoImpl(
      id: json['id'] as String,
      schoolId: json['school_id'] as String,
      studentId: json['student_id'] as String,
      studentName: json['student_name'] as String?,
      className: json['class_name'] as String?,
      title: json['title'] as String,
      amount: json['amount'] as num,
      issueDate: DateTime.parse(json['issue_date'] as String),
      dueDate: DateTime.parse(json['due_date'] as String),
      status: json['status'] as String,
      paidDate: json['paid_date'] == null
          ? null
          : DateTime.parse(json['paid_date'] as String),
    );

Map<String, dynamic> _$$FeeChallanDtoImplToJson(_$FeeChallanDtoImpl instance) =>
    <String, dynamic>{
      'id': instance.id,
      'school_id': instance.schoolId,
      'student_id': instance.studentId,
      'student_name': instance.studentName,
      'class_name': instance.className,
      'title': instance.title,
      'amount': instance.amount,
      'issue_date': instance.issueDate.toIso8601String(),
      'due_date': instance.dueDate.toIso8601String(),
      'status': instance.status,
      'paid_date': instance.paidDate?.toIso8601String(),
    };
