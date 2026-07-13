// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'school_class.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$SchoolClassImpl _$$SchoolClassImplFromJson(Map<String, dynamic> json) =>
    _$SchoolClassImpl(
      id: json['id'] as String,
      sectionId: json['sectionId'] as String,
      name: json['name'] as String,
      studentCount: (json['studentCount'] as num?)?.toInt() ?? 0,
      sectionName: json['sectionName'] as String?,
      classType: json['classType'] as String?,
      teacherId: json['teacherId'] as String?,
      teacherName: json['teacherName'] as String?,
      totalWeekDays: (json['totalWeekDays'] as num?)?.toInt(),
      capacity: (json['capacity'] as num?)?.toInt(),
      description: json['description'] as String?,
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
    );

Map<String, dynamic> _$$SchoolClassImplToJson(_$SchoolClassImpl instance) =>
    <String, dynamic>{
      'id': instance.id,
      'sectionId': instance.sectionId,
      'name': instance.name,
      'studentCount': instance.studentCount,
      'sectionName': instance.sectionName,
      'classType': instance.classType,
      'teacherId': instance.teacherId,
      'teacherName': instance.teacherName,
      'totalWeekDays': instance.totalWeekDays,
      'capacity': instance.capacity,
      'description': instance.description,
      'createdAt': instance.createdAt.toIso8601String(),
      'updatedAt': instance.updatedAt.toIso8601String(),
    };
