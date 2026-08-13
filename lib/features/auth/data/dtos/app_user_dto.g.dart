// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_user_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$AppUserDtoImpl _$$AppUserDtoImplFromJson(Map<String, dynamic> json) =>
    _$AppUserDtoImpl(
      id: json['id'] as String,
      schoolId: json['school_id'] as String,
      fullName: json['full_name'] as String,
      email: json['email'] as String,
      role: json['role'] as String,
      avatarUrl: json['avatar_url'] as String?,
      studentId: json['student_id'] as String?,
    );

Map<String, dynamic> _$$AppUserDtoImplToJson(_$AppUserDtoImpl instance) =>
    <String, dynamic>{
      'id': instance.id,
      'school_id': instance.schoolId,
      'full_name': instance.fullName,
      'email': instance.email,
      'role': instance.role,
      'avatar_url': instance.avatarUrl,
      'student_id': instance.studentId,
    };
