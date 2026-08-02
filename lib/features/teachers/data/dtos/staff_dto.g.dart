// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'staff_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$StaffDtoImpl _$$StaffDtoImplFromJson(Map<String, dynamic> json) =>
    _$StaffDtoImpl(
      id: json['id'] as String,
      schoolId: json['school_id'] as String,
      fullName: json['full_name'] as String,
      post: json['post'] as String,
      privilege: json['privilege'] as String,
      status: json['status'] as String,
      profileId: json['profile_id'] as String?,
      email: json['email'] as String?,
      phone: json['phone'] as String?,
      gender: json['gender'] as String?,
      qualification: json['qualification'] as String?,
      experienceYears: (json['experience_years'] as num?)?.toInt(),
      joiningDate: json['joining_date'] as String?,
      avatarUrl: json['avatar_url'] as String?,
    );

Map<String, dynamic> _$$StaffDtoImplToJson(_$StaffDtoImpl instance) =>
    <String, dynamic>{
      'id': instance.id,
      'school_id': instance.schoolId,
      'full_name': instance.fullName,
      'post': instance.post,
      'privilege': instance.privilege,
      'status': instance.status,
      'profile_id': instance.profileId,
      'email': instance.email,
      'phone': instance.phone,
      'gender': instance.gender,
      'qualification': instance.qualification,
      'experience_years': instance.experienceYears,
      'joining_date': instance.joiningDate,
      'avatar_url': instance.avatarUrl,
    };
