// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'staff_dto.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

StaffDto _$StaffDtoFromJson(Map<String, dynamic> json) {
  return _StaffDto.fromJson(json);
}

/// @nodoc
mixin _$StaffDto {
  String get id => throw _privateConstructorUsedError;
  @JsonKey(name: 'school_id')
  String get schoolId => throw _privateConstructorUsedError;
  @JsonKey(name: 'full_name')
  String get fullName => throw _privateConstructorUsedError;
  String get post => throw _privateConstructorUsedError;
  String get privilege => throw _privateConstructorUsedError;
  String get status => throw _privateConstructorUsedError;
  @JsonKey(name: 'profile_id')
  String? get profileId => throw _privateConstructorUsedError;
  String? get email => throw _privateConstructorUsedError;
  String? get phone => throw _privateConstructorUsedError;
  String? get gender => throw _privateConstructorUsedError;
  String? get qualification => throw _privateConstructorUsedError;
  @JsonKey(name: 'experience_years')
  int? get experienceYears => throw _privateConstructorUsedError;
  @JsonKey(name: 'joining_date')
  String? get joiningDate => throw _privateConstructorUsedError;
  @JsonKey(name: 'avatar_url')
  String? get avatarUrl => throw _privateConstructorUsedError;

  /// Serializes this StaffDto to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of StaffDto
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $StaffDtoCopyWith<StaffDto> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $StaffDtoCopyWith<$Res> {
  factory $StaffDtoCopyWith(StaffDto value, $Res Function(StaffDto) then) =
      _$StaffDtoCopyWithImpl<$Res, StaffDto>;
  @useResult
  $Res call({
    String id,
    @JsonKey(name: 'school_id') String schoolId,
    @JsonKey(name: 'full_name') String fullName,
    String post,
    String privilege,
    String status,
    @JsonKey(name: 'profile_id') String? profileId,
    String? email,
    String? phone,
    String? gender,
    String? qualification,
    @JsonKey(name: 'experience_years') int? experienceYears,
    @JsonKey(name: 'joining_date') String? joiningDate,
    @JsonKey(name: 'avatar_url') String? avatarUrl,
  });
}

/// @nodoc
class _$StaffDtoCopyWithImpl<$Res, $Val extends StaffDto>
    implements $StaffDtoCopyWith<$Res> {
  _$StaffDtoCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of StaffDto
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? schoolId = null,
    Object? fullName = null,
    Object? post = null,
    Object? privilege = null,
    Object? status = null,
    Object? profileId = freezed,
    Object? email = freezed,
    Object? phone = freezed,
    Object? gender = freezed,
    Object? qualification = freezed,
    Object? experienceYears = freezed,
    Object? joiningDate = freezed,
    Object? avatarUrl = freezed,
  }) {
    return _then(
      _value.copyWith(
            id: null == id
                ? _value.id
                : id // ignore: cast_nullable_to_non_nullable
                      as String,
            schoolId: null == schoolId
                ? _value.schoolId
                : schoolId // ignore: cast_nullable_to_non_nullable
                      as String,
            fullName: null == fullName
                ? _value.fullName
                : fullName // ignore: cast_nullable_to_non_nullable
                      as String,
            post: null == post
                ? _value.post
                : post // ignore: cast_nullable_to_non_nullable
                      as String,
            privilege: null == privilege
                ? _value.privilege
                : privilege // ignore: cast_nullable_to_non_nullable
                      as String,
            status: null == status
                ? _value.status
                : status // ignore: cast_nullable_to_non_nullable
                      as String,
            profileId: freezed == profileId
                ? _value.profileId
                : profileId // ignore: cast_nullable_to_non_nullable
                      as String?,
            email: freezed == email
                ? _value.email
                : email // ignore: cast_nullable_to_non_nullable
                      as String?,
            phone: freezed == phone
                ? _value.phone
                : phone // ignore: cast_nullable_to_non_nullable
                      as String?,
            gender: freezed == gender
                ? _value.gender
                : gender // ignore: cast_nullable_to_non_nullable
                      as String?,
            qualification: freezed == qualification
                ? _value.qualification
                : qualification // ignore: cast_nullable_to_non_nullable
                      as String?,
            experienceYears: freezed == experienceYears
                ? _value.experienceYears
                : experienceYears // ignore: cast_nullable_to_non_nullable
                      as int?,
            joiningDate: freezed == joiningDate
                ? _value.joiningDate
                : joiningDate // ignore: cast_nullable_to_non_nullable
                      as String?,
            avatarUrl: freezed == avatarUrl
                ? _value.avatarUrl
                : avatarUrl // ignore: cast_nullable_to_non_nullable
                      as String?,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$StaffDtoImplCopyWith<$Res>
    implements $StaffDtoCopyWith<$Res> {
  factory _$$StaffDtoImplCopyWith(
    _$StaffDtoImpl value,
    $Res Function(_$StaffDtoImpl) then,
  ) = __$$StaffDtoImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String id,
    @JsonKey(name: 'school_id') String schoolId,
    @JsonKey(name: 'full_name') String fullName,
    String post,
    String privilege,
    String status,
    @JsonKey(name: 'profile_id') String? profileId,
    String? email,
    String? phone,
    String? gender,
    String? qualification,
    @JsonKey(name: 'experience_years') int? experienceYears,
    @JsonKey(name: 'joining_date') String? joiningDate,
    @JsonKey(name: 'avatar_url') String? avatarUrl,
  });
}

/// @nodoc
class __$$StaffDtoImplCopyWithImpl<$Res>
    extends _$StaffDtoCopyWithImpl<$Res, _$StaffDtoImpl>
    implements _$$StaffDtoImplCopyWith<$Res> {
  __$$StaffDtoImplCopyWithImpl(
    _$StaffDtoImpl _value,
    $Res Function(_$StaffDtoImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of StaffDto
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? schoolId = null,
    Object? fullName = null,
    Object? post = null,
    Object? privilege = null,
    Object? status = null,
    Object? profileId = freezed,
    Object? email = freezed,
    Object? phone = freezed,
    Object? gender = freezed,
    Object? qualification = freezed,
    Object? experienceYears = freezed,
    Object? joiningDate = freezed,
    Object? avatarUrl = freezed,
  }) {
    return _then(
      _$StaffDtoImpl(
        id: null == id
            ? _value.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String,
        schoolId: null == schoolId
            ? _value.schoolId
            : schoolId // ignore: cast_nullable_to_non_nullable
                  as String,
        fullName: null == fullName
            ? _value.fullName
            : fullName // ignore: cast_nullable_to_non_nullable
                  as String,
        post: null == post
            ? _value.post
            : post // ignore: cast_nullable_to_non_nullable
                  as String,
        privilege: null == privilege
            ? _value.privilege
            : privilege // ignore: cast_nullable_to_non_nullable
                  as String,
        status: null == status
            ? _value.status
            : status // ignore: cast_nullable_to_non_nullable
                  as String,
        profileId: freezed == profileId
            ? _value.profileId
            : profileId // ignore: cast_nullable_to_non_nullable
                  as String?,
        email: freezed == email
            ? _value.email
            : email // ignore: cast_nullable_to_non_nullable
                  as String?,
        phone: freezed == phone
            ? _value.phone
            : phone // ignore: cast_nullable_to_non_nullable
                  as String?,
        gender: freezed == gender
            ? _value.gender
            : gender // ignore: cast_nullable_to_non_nullable
                  as String?,
        qualification: freezed == qualification
            ? _value.qualification
            : qualification // ignore: cast_nullable_to_non_nullable
                  as String?,
        experienceYears: freezed == experienceYears
            ? _value.experienceYears
            : experienceYears // ignore: cast_nullable_to_non_nullable
                  as int?,
        joiningDate: freezed == joiningDate
            ? _value.joiningDate
            : joiningDate // ignore: cast_nullable_to_non_nullable
                  as String?,
        avatarUrl: freezed == avatarUrl
            ? _value.avatarUrl
            : avatarUrl // ignore: cast_nullable_to_non_nullable
                  as String?,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$StaffDtoImpl extends _StaffDto {
  const _$StaffDtoImpl({
    required this.id,
    @JsonKey(name: 'school_id') required this.schoolId,
    @JsonKey(name: 'full_name') required this.fullName,
    required this.post,
    required this.privilege,
    required this.status,
    @JsonKey(name: 'profile_id') this.profileId,
    this.email,
    this.phone,
    this.gender,
    this.qualification,
    @JsonKey(name: 'experience_years') this.experienceYears,
    @JsonKey(name: 'joining_date') this.joiningDate,
    @JsonKey(name: 'avatar_url') this.avatarUrl,
  }) : super._();

  factory _$StaffDtoImpl.fromJson(Map<String, dynamic> json) =>
      _$$StaffDtoImplFromJson(json);

  @override
  final String id;
  @override
  @JsonKey(name: 'school_id')
  final String schoolId;
  @override
  @JsonKey(name: 'full_name')
  final String fullName;
  @override
  final String post;
  @override
  final String privilege;
  @override
  final String status;
  @override
  @JsonKey(name: 'profile_id')
  final String? profileId;
  @override
  final String? email;
  @override
  final String? phone;
  @override
  final String? gender;
  @override
  final String? qualification;
  @override
  @JsonKey(name: 'experience_years')
  final int? experienceYears;
  @override
  @JsonKey(name: 'joining_date')
  final String? joiningDate;
  @override
  @JsonKey(name: 'avatar_url')
  final String? avatarUrl;

  @override
  String toString() {
    return 'StaffDto(id: $id, schoolId: $schoolId, fullName: $fullName, post: $post, privilege: $privilege, status: $status, profileId: $profileId, email: $email, phone: $phone, gender: $gender, qualification: $qualification, experienceYears: $experienceYears, joiningDate: $joiningDate, avatarUrl: $avatarUrl)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$StaffDtoImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.schoolId, schoolId) ||
                other.schoolId == schoolId) &&
            (identical(other.fullName, fullName) ||
                other.fullName == fullName) &&
            (identical(other.post, post) || other.post == post) &&
            (identical(other.privilege, privilege) ||
                other.privilege == privilege) &&
            (identical(other.status, status) || other.status == status) &&
            (identical(other.profileId, profileId) ||
                other.profileId == profileId) &&
            (identical(other.email, email) || other.email == email) &&
            (identical(other.phone, phone) || other.phone == phone) &&
            (identical(other.gender, gender) || other.gender == gender) &&
            (identical(other.qualification, qualification) ||
                other.qualification == qualification) &&
            (identical(other.experienceYears, experienceYears) ||
                other.experienceYears == experienceYears) &&
            (identical(other.joiningDate, joiningDate) ||
                other.joiningDate == joiningDate) &&
            (identical(other.avatarUrl, avatarUrl) ||
                other.avatarUrl == avatarUrl));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
    runtimeType,
    id,
    schoolId,
    fullName,
    post,
    privilege,
    status,
    profileId,
    email,
    phone,
    gender,
    qualification,
    experienceYears,
    joiningDate,
    avatarUrl,
  );

  /// Create a copy of StaffDto
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$StaffDtoImplCopyWith<_$StaffDtoImpl> get copyWith =>
      __$$StaffDtoImplCopyWithImpl<_$StaffDtoImpl>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$StaffDtoImplToJson(this);
  }
}

abstract class _StaffDto extends StaffDto {
  const factory _StaffDto({
    required final String id,
    @JsonKey(name: 'school_id') required final String schoolId,
    @JsonKey(name: 'full_name') required final String fullName,
    required final String post,
    required final String privilege,
    required final String status,
    @JsonKey(name: 'profile_id') final String? profileId,
    final String? email,
    final String? phone,
    final String? gender,
    final String? qualification,
    @JsonKey(name: 'experience_years') final int? experienceYears,
    @JsonKey(name: 'joining_date') final String? joiningDate,
    @JsonKey(name: 'avatar_url') final String? avatarUrl,
  }) = _$StaffDtoImpl;
  const _StaffDto._() : super._();

  factory _StaffDto.fromJson(Map<String, dynamic> json) =
      _$StaffDtoImpl.fromJson;

  @override
  String get id;
  @override
  @JsonKey(name: 'school_id')
  String get schoolId;
  @override
  @JsonKey(name: 'full_name')
  String get fullName;
  @override
  String get post;
  @override
  String get privilege;
  @override
  String get status;
  @override
  @JsonKey(name: 'profile_id')
  String? get profileId;
  @override
  String? get email;
  @override
  String? get phone;
  @override
  String? get gender;
  @override
  String? get qualification;
  @override
  @JsonKey(name: 'experience_years')
  int? get experienceYears;
  @override
  @JsonKey(name: 'joining_date')
  String? get joiningDate;
  @override
  @JsonKey(name: 'avatar_url')
  String? get avatarUrl;

  /// Create a copy of StaffDto
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$StaffDtoImplCopyWith<_$StaffDtoImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
