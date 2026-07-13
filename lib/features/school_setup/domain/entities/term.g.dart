// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'term.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$TermImpl _$$TermImplFromJson(Map<String, dynamic> json) => _$TermImpl(
  id: json['id'] as String,
  schoolId: json['schoolId'] as String,
  academicYearId: json['academicYearId'] as String,
  academicYearName: json['academicYearName'] as String?,
  name: json['name'] as String,
  startDate: json['startDate'] == null
      ? null
      : DateTime.parse(json['startDate'] as String),
  endDate: json['endDate'] == null
      ? null
      : DateTime.parse(json['endDate'] as String),
  createdAt: DateTime.parse(json['createdAt'] as String),
);

Map<String, dynamic> _$$TermImplToJson(_$TermImpl instance) =>
    <String, dynamic>{
      'id': instance.id,
      'schoolId': instance.schoolId,
      'academicYearId': instance.academicYearId,
      'academicYearName': instance.academicYearName,
      'name': instance.name,
      'startDate': instance.startDate?.toIso8601String(),
      'endDate': instance.endDate?.toIso8601String(),
      'createdAt': instance.createdAt.toIso8601String(),
    };
