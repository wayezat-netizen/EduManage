// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'teacher_remark.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$TeacherRemarkImpl _$$TeacherRemarkImplFromJson(Map<String, dynamic> json) =>
    _$TeacherRemarkImpl(
      id: json['id'] as String,
      studentId: json['studentId'] as String,
      studentName: json['studentName'] as String,
      classId: json['classId'] as String,
      className: json['className'] as String,
      periodName: json['periodName'] as String,
      remarks: json['remarks'] as String,
      academicProgress: json['academicProgress'] as String? ?? 'Good',
      conduct: json['conduct'] as String?,
      teacherName: json['teacherName'] as String?,
      updatedAt: json['updatedAt'] == null
          ? null
          : DateTime.parse(json['updatedAt'] as String),
    );

Map<String, dynamic> _$$TeacherRemarkImplToJson(_$TeacherRemarkImpl instance) =>
    <String, dynamic>{
      'id': instance.id,
      'studentId': instance.studentId,
      'studentName': instance.studentName,
      'classId': instance.classId,
      'className': instance.className,
      'periodName': instance.periodName,
      'remarks': instance.remarks,
      'academicProgress': instance.academicProgress,
      'conduct': instance.conduct,
      'teacherName': instance.teacherName,
      'updatedAt': instance.updatedAt?.toIso8601String(),
    };
