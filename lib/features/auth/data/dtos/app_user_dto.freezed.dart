// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'app_user_dto.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

AppUserDto _$AppUserDtoFromJson(Map<String, dynamic> json) {
  return _AppUserDto.fromJson(json);
}

/// @nodoc
mixin _$AppUserDto {
  String get id => throw _privateConstructorUsedError;
  @JsonKey(name: 'school_id')
  String get schoolId => throw _privateConstructorUsedError;
  @JsonKey(name: 'full_name')
  String get fullName => throw _privateConstructorUsedError;
  String get email => throw _privateConstructorUsedError;
  String get role => throw _privateConstructorUsedError;
  @JsonKey(name: 'avatar_url')
  String? get avatarUrl => throw _privateConstructorUsedError;
  @JsonKey(name: 'student_id')
  String? get studentId => throw _privateConstructorUsedError; // <-- naya
  @JsonKey(name: 'needs_password_change')
  bool get needsPasswordChange => throw _privateConstructorUsedError;

  /// Serializes this AppUserDto to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of AppUserDto
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $AppUserDtoCopyWith<AppUserDto> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $AppUserDtoCopyWith<$Res> {
  factory $AppUserDtoCopyWith(
    AppUserDto value,
    $Res Function(AppUserDto) then,
  ) = _$AppUserDtoCopyWithImpl<$Res, AppUserDto>;
  @useResult
  $Res call({
    String id,
    @JsonKey(name: 'school_id') String schoolId,
    @JsonKey(name: 'full_name') String fullName,
    String email,
    String role,
    @JsonKey(name: 'avatar_url') String? avatarUrl,
    @JsonKey(name: 'student_id') String? studentId,
    @JsonKey(name: 'needs_password_change') bool needsPasswordChange,
  });
}

/// @nodoc
class _$AppUserDtoCopyWithImpl<$Res, $Val extends AppUserDto>
    implements $AppUserDtoCopyWith<$Res> {
  _$AppUserDtoCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of AppUserDto
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? schoolId = null,
    Object? fullName = null,
    Object? email = null,
    Object? role = null,
    Object? avatarUrl = freezed,
    Object? studentId = freezed,
    Object? needsPasswordChange = null,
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
            email: null == email
                ? _value.email
                : email // ignore: cast_nullable_to_non_nullable
                      as String,
            role: null == role
                ? _value.role
                : role // ignore: cast_nullable_to_non_nullable
                      as String,
            avatarUrl: freezed == avatarUrl
                ? _value.avatarUrl
                : avatarUrl // ignore: cast_nullable_to_non_nullable
                      as String?,
            studentId: freezed == studentId
                ? _value.studentId
                : studentId // ignore: cast_nullable_to_non_nullable
                      as String?,
            needsPasswordChange: null == needsPasswordChange
                ? _value.needsPasswordChange
                : needsPasswordChange // ignore: cast_nullable_to_non_nullable
                      as bool,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$AppUserDtoImplCopyWith<$Res>
    implements $AppUserDtoCopyWith<$Res> {
  factory _$$AppUserDtoImplCopyWith(
    _$AppUserDtoImpl value,
    $Res Function(_$AppUserDtoImpl) then,
  ) = __$$AppUserDtoImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String id,
    @JsonKey(name: 'school_id') String schoolId,
    @JsonKey(name: 'full_name') String fullName,
    String email,
    String role,
    @JsonKey(name: 'avatar_url') String? avatarUrl,
    @JsonKey(name: 'student_id') String? studentId,
    @JsonKey(name: 'needs_password_change') bool needsPasswordChange,
  });
}

/// @nodoc
class __$$AppUserDtoImplCopyWithImpl<$Res>
    extends _$AppUserDtoCopyWithImpl<$Res, _$AppUserDtoImpl>
    implements _$$AppUserDtoImplCopyWith<$Res> {
  __$$AppUserDtoImplCopyWithImpl(
    _$AppUserDtoImpl _value,
    $Res Function(_$AppUserDtoImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of AppUserDto
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? schoolId = null,
    Object? fullName = null,
    Object? email = null,
    Object? role = null,
    Object? avatarUrl = freezed,
    Object? studentId = freezed,
    Object? needsPasswordChange = null,
  }) {
    return _then(
      _$AppUserDtoImpl(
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
        email: null == email
            ? _value.email
            : email // ignore: cast_nullable_to_non_nullable
                  as String,
        role: null == role
            ? _value.role
            : role // ignore: cast_nullable_to_non_nullable
                  as String,
        avatarUrl: freezed == avatarUrl
            ? _value.avatarUrl
            : avatarUrl // ignore: cast_nullable_to_non_nullable
                  as String?,
        studentId: freezed == studentId
            ? _value.studentId
            : studentId // ignore: cast_nullable_to_non_nullable
                  as String?,
        needsPasswordChange: null == needsPasswordChange
            ? _value.needsPasswordChange
            : needsPasswordChange // ignore: cast_nullable_to_non_nullable
                  as bool,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$AppUserDtoImpl extends _AppUserDto {
  const _$AppUserDtoImpl({
    required this.id,
    @JsonKey(name: 'school_id') required this.schoolId,
    @JsonKey(name: 'full_name') required this.fullName,
    required this.email,
    required this.role,
    @JsonKey(name: 'avatar_url') this.avatarUrl,
    @JsonKey(name: 'student_id') this.studentId,
    @JsonKey(name: 'needs_password_change') this.needsPasswordChange = false,
  }) : super._();

  factory _$AppUserDtoImpl.fromJson(Map<String, dynamic> json) =>
      _$$AppUserDtoImplFromJson(json);

  @override
  final String id;
  @override
  @JsonKey(name: 'school_id')
  final String schoolId;
  @override
  @JsonKey(name: 'full_name')
  final String fullName;
  @override
  final String email;
  @override
  final String role;
  @override
  @JsonKey(name: 'avatar_url')
  final String? avatarUrl;
  @override
  @JsonKey(name: 'student_id')
  final String? studentId;
  // <-- naya
  @override
  @JsonKey(name: 'needs_password_change')
  final bool needsPasswordChange;

  @override
  String toString() {
    return 'AppUserDto(id: $id, schoolId: $schoolId, fullName: $fullName, email: $email, role: $role, avatarUrl: $avatarUrl, studentId: $studentId, needsPasswordChange: $needsPasswordChange)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$AppUserDtoImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.schoolId, schoolId) ||
                other.schoolId == schoolId) &&
            (identical(other.fullName, fullName) ||
                other.fullName == fullName) &&
            (identical(other.email, email) || other.email == email) &&
            (identical(other.role, role) || other.role == role) &&
            (identical(other.avatarUrl, avatarUrl) ||
                other.avatarUrl == avatarUrl) &&
            (identical(other.studentId, studentId) ||
                other.studentId == studentId) &&
            (identical(other.needsPasswordChange, needsPasswordChange) ||
                other.needsPasswordChange == needsPasswordChange));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
    runtimeType,
    id,
    schoolId,
    fullName,
    email,
    role,
    avatarUrl,
    studentId,
    needsPasswordChange,
  );

  /// Create a copy of AppUserDto
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$AppUserDtoImplCopyWith<_$AppUserDtoImpl> get copyWith =>
      __$$AppUserDtoImplCopyWithImpl<_$AppUserDtoImpl>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$AppUserDtoImplToJson(this);
  }
}

abstract class _AppUserDto extends AppUserDto {
  const factory _AppUserDto({
    required final String id,
    @JsonKey(name: 'school_id') required final String schoolId,
    @JsonKey(name: 'full_name') required final String fullName,
    required final String email,
    required final String role,
    @JsonKey(name: 'avatar_url') final String? avatarUrl,
    @JsonKey(name: 'student_id') final String? studentId,
    @JsonKey(name: 'needs_password_change') final bool needsPasswordChange,
  }) = _$AppUserDtoImpl;
  const _AppUserDto._() : super._();

  factory _AppUserDto.fromJson(Map<String, dynamic> json) =
      _$AppUserDtoImpl.fromJson;

  @override
  String get id;
  @override
  @JsonKey(name: 'school_id')
  String get schoolId;
  @override
  @JsonKey(name: 'full_name')
  String get fullName;
  @override
  String get email;
  @override
  String get role;
  @override
  @JsonKey(name: 'avatar_url')
  String? get avatarUrl;
  @override
  @JsonKey(name: 'student_id')
  String? get studentId; // <-- naya
  @override
  @JsonKey(name: 'needs_password_change')
  bool get needsPasswordChange;

  /// Create a copy of AppUserDto
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$AppUserDtoImplCopyWith<_$AppUserDtoImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
