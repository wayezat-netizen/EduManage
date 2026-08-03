// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'teacher_assignment_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$TeacherAssignmentDtoImpl _$$TeacherAssignmentDtoImplFromJson(
  Map<String, dynamic> json,
) => _$TeacherAssignmentDtoImpl(
  id: json['id'] as String,
  staffId: json['staff_id'] as String,
  subjectId: json['subject_id'] as String,
  classId: json['class_id'] as String,
  subjectName: json['subject_name'] as String?,
  className: json['class_name'] as String?,
  curriculumType: json['curriculum_type'] as String?,
  weekday: (json['weekday'] as num?)?.toInt(),
  period: json['period'] as String?,
  room: json['room'] as String?,
);

Map<String, dynamic> _$$TeacherAssignmentDtoImplToJson(
  _$TeacherAssignmentDtoImpl instance,
) => <String, dynamic>{
  'id': instance.id,
  'staff_id': instance.staffId,
  'subject_id': instance.subjectId,
  'class_id': instance.classId,
  'subject_name': instance.subjectName,
  'class_name': instance.className,
  'curriculum_type': instance.curriculumType,
  'weekday': instance.weekday,
  'period': instance.period,
  'room': instance.room,
};
