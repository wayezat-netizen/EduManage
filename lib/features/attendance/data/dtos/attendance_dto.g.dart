// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'attendance_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$AttendanceDtoImpl _$$AttendanceDtoImplFromJson(Map<String, dynamic> json) =>
    _$AttendanceDtoImpl(
      id: json['id'] as String,
      schoolId: json['school_id'] as String,
      studentId: json['student_id'] as String,
      classId: json['class_id'] as String,
      date: json['date'] as String,
      status: json['status'] as String,
      studentName: json['student_name'] as String?,
      rollNo: json['roll_no'] as String?,
    );

Map<String, dynamic> _$$AttendanceDtoImplToJson(_$AttendanceDtoImpl instance) =>
    <String, dynamic>{
      'id': instance.id,
      'school_id': instance.schoolId,
      'student_id': instance.studentId,
      'class_id': instance.classId,
      'date': instance.date,
      'status': instance.status,
      'student_name': instance.studentName,
      'roll_no': instance.rollNo,
    };
