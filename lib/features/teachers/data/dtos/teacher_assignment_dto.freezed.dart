// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'teacher_assignment_dto.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

TeacherAssignmentDto _$TeacherAssignmentDtoFromJson(Map<String, dynamic> json) {
  return _TeacherAssignmentDto.fromJson(json);
}

/// @nodoc
mixin _$TeacherAssignmentDto {
  String get id => throw _privateConstructorUsedError;
  @JsonKey(name: 'staff_id')
  String get staffId => throw _privateConstructorUsedError;
  @JsonKey(name: 'subject_id')
  String get subjectId => throw _privateConstructorUsedError;
  @JsonKey(name: 'class_id')
  String get classId => throw _privateConstructorUsedError;
  @JsonKey(name: 'subject_name')
  String? get subjectName => throw _privateConstructorUsedError;
  @JsonKey(name: 'class_name')
  String? get className => throw _privateConstructorUsedError;
  @JsonKey(name: 'curriculum_type')
  String? get curriculumType => throw _privateConstructorUsedError;
  int? get weekday => throw _privateConstructorUsedError;
  String? get period => throw _privateConstructorUsedError;
  String? get room => throw _privateConstructorUsedError;

  /// Serializes this TeacherAssignmentDto to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of TeacherAssignmentDto
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $TeacherAssignmentDtoCopyWith<TeacherAssignmentDto> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $TeacherAssignmentDtoCopyWith<$Res> {
  factory $TeacherAssignmentDtoCopyWith(
    TeacherAssignmentDto value,
    $Res Function(TeacherAssignmentDto) then,
  ) = _$TeacherAssignmentDtoCopyWithImpl<$Res, TeacherAssignmentDto>;
  @useResult
  $Res call({
    String id,
    @JsonKey(name: 'staff_id') String staffId,
    @JsonKey(name: 'subject_id') String subjectId,
    @JsonKey(name: 'class_id') String classId,
    @JsonKey(name: 'subject_name') String? subjectName,
    @JsonKey(name: 'class_name') String? className,
    @JsonKey(name: 'curriculum_type') String? curriculumType,
    int? weekday,
    String? period,
    String? room,
  });
}

/// @nodoc
class _$TeacherAssignmentDtoCopyWithImpl<
  $Res,
  $Val extends TeacherAssignmentDto
>
    implements $TeacherAssignmentDtoCopyWith<$Res> {
  _$TeacherAssignmentDtoCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of TeacherAssignmentDto
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? staffId = null,
    Object? subjectId = null,
    Object? classId = null,
    Object? subjectName = freezed,
    Object? className = freezed,
    Object? curriculumType = freezed,
    Object? weekday = freezed,
    Object? period = freezed,
    Object? room = freezed,
  }) {
    return _then(
      _value.copyWith(
            id: null == id
                ? _value.id
                : id // ignore: cast_nullable_to_non_nullable
                      as String,
            staffId: null == staffId
                ? _value.staffId
                : staffId // ignore: cast_nullable_to_non_nullable
                      as String,
            subjectId: null == subjectId
                ? _value.subjectId
                : subjectId // ignore: cast_nullable_to_non_nullable
                      as String,
            classId: null == classId
                ? _value.classId
                : classId // ignore: cast_nullable_to_non_nullable
                      as String,
            subjectName: freezed == subjectName
                ? _value.subjectName
                : subjectName // ignore: cast_nullable_to_non_nullable
                      as String?,
            className: freezed == className
                ? _value.className
                : className // ignore: cast_nullable_to_non_nullable
                      as String?,
            curriculumType: freezed == curriculumType
                ? _value.curriculumType
                : curriculumType // ignore: cast_nullable_to_non_nullable
                      as String?,
            weekday: freezed == weekday
                ? _value.weekday
                : weekday // ignore: cast_nullable_to_non_nullable
                      as int?,
            period: freezed == period
                ? _value.period
                : period // ignore: cast_nullable_to_non_nullable
                      as String?,
            room: freezed == room
                ? _value.room
                : room // ignore: cast_nullable_to_non_nullable
                      as String?,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$TeacherAssignmentDtoImplCopyWith<$Res>
    implements $TeacherAssignmentDtoCopyWith<$Res> {
  factory _$$TeacherAssignmentDtoImplCopyWith(
    _$TeacherAssignmentDtoImpl value,
    $Res Function(_$TeacherAssignmentDtoImpl) then,
  ) = __$$TeacherAssignmentDtoImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String id,
    @JsonKey(name: 'staff_id') String staffId,
    @JsonKey(name: 'subject_id') String subjectId,
    @JsonKey(name: 'class_id') String classId,
    @JsonKey(name: 'subject_name') String? subjectName,
    @JsonKey(name: 'class_name') String? className,
    @JsonKey(name: 'curriculum_type') String? curriculumType,
    int? weekday,
    String? period,
    String? room,
  });
}

/// @nodoc
class __$$TeacherAssignmentDtoImplCopyWithImpl<$Res>
    extends _$TeacherAssignmentDtoCopyWithImpl<$Res, _$TeacherAssignmentDtoImpl>
    implements _$$TeacherAssignmentDtoImplCopyWith<$Res> {
  __$$TeacherAssignmentDtoImplCopyWithImpl(
    _$TeacherAssignmentDtoImpl _value,
    $Res Function(_$TeacherAssignmentDtoImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of TeacherAssignmentDto
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? staffId = null,
    Object? subjectId = null,
    Object? classId = null,
    Object? subjectName = freezed,
    Object? className = freezed,
    Object? curriculumType = freezed,
    Object? weekday = freezed,
    Object? period = freezed,
    Object? room = freezed,
  }) {
    return _then(
      _$TeacherAssignmentDtoImpl(
        id: null == id
            ? _value.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String,
        staffId: null == staffId
            ? _value.staffId
            : staffId // ignore: cast_nullable_to_non_nullable
                  as String,
        subjectId: null == subjectId
            ? _value.subjectId
            : subjectId // ignore: cast_nullable_to_non_nullable
                  as String,
        classId: null == classId
            ? _value.classId
            : classId // ignore: cast_nullable_to_non_nullable
                  as String,
        subjectName: freezed == subjectName
            ? _value.subjectName
            : subjectName // ignore: cast_nullable_to_non_nullable
                  as String?,
        className: freezed == className
            ? _value.className
            : className // ignore: cast_nullable_to_non_nullable
                  as String?,
        curriculumType: freezed == curriculumType
            ? _value.curriculumType
            : curriculumType // ignore: cast_nullable_to_non_nullable
                  as String?,
        weekday: freezed == weekday
            ? _value.weekday
            : weekday // ignore: cast_nullable_to_non_nullable
                  as int?,
        period: freezed == period
            ? _value.period
            : period // ignore: cast_nullable_to_non_nullable
                  as String?,
        room: freezed == room
            ? _value.room
            : room // ignore: cast_nullable_to_non_nullable
                  as String?,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$TeacherAssignmentDtoImpl extends _TeacherAssignmentDto {
  const _$TeacherAssignmentDtoImpl({
    required this.id,
    @JsonKey(name: 'staff_id') required this.staffId,
    @JsonKey(name: 'subject_id') required this.subjectId,
    @JsonKey(name: 'class_id') required this.classId,
    @JsonKey(name: 'subject_name') this.subjectName,
    @JsonKey(name: 'class_name') this.className,
    @JsonKey(name: 'curriculum_type') this.curriculumType,
    this.weekday,
    this.period,
    this.room,
  }) : super._();

  factory _$TeacherAssignmentDtoImpl.fromJson(Map<String, dynamic> json) =>
      _$$TeacherAssignmentDtoImplFromJson(json);

  @override
  final String id;
  @override
  @JsonKey(name: 'staff_id')
  final String staffId;
  @override
  @JsonKey(name: 'subject_id')
  final String subjectId;
  @override
  @JsonKey(name: 'class_id')
  final String classId;
  @override
  @JsonKey(name: 'subject_name')
  final String? subjectName;
  @override
  @JsonKey(name: 'class_name')
  final String? className;
  @override
  @JsonKey(name: 'curriculum_type')
  final String? curriculumType;
  @override
  final int? weekday;
  @override
  final String? period;
  @override
  final String? room;

  @override
  String toString() {
    return 'TeacherAssignmentDto(id: $id, staffId: $staffId, subjectId: $subjectId, classId: $classId, subjectName: $subjectName, className: $className, curriculumType: $curriculumType, weekday: $weekday, period: $period, room: $room)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$TeacherAssignmentDtoImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.staffId, staffId) || other.staffId == staffId) &&
            (identical(other.subjectId, subjectId) ||
                other.subjectId == subjectId) &&
            (identical(other.classId, classId) || other.classId == classId) &&
            (identical(other.subjectName, subjectName) ||
                other.subjectName == subjectName) &&
            (identical(other.className, className) ||
                other.className == className) &&
            (identical(other.curriculumType, curriculumType) ||
                other.curriculumType == curriculumType) &&
            (identical(other.weekday, weekday) || other.weekday == weekday) &&
            (identical(other.period, period) || other.period == period) &&
            (identical(other.room, room) || other.room == room));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
    runtimeType,
    id,
    staffId,
    subjectId,
    classId,
    subjectName,
    className,
    curriculumType,
    weekday,
    period,
    room,
  );

  /// Create a copy of TeacherAssignmentDto
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$TeacherAssignmentDtoImplCopyWith<_$TeacherAssignmentDtoImpl>
  get copyWith =>
      __$$TeacherAssignmentDtoImplCopyWithImpl<_$TeacherAssignmentDtoImpl>(
        this,
        _$identity,
      );

  @override
  Map<String, dynamic> toJson() {
    return _$$TeacherAssignmentDtoImplToJson(this);
  }
}

abstract class _TeacherAssignmentDto extends TeacherAssignmentDto {
  const factory _TeacherAssignmentDto({
    required final String id,
    @JsonKey(name: 'staff_id') required final String staffId,
    @JsonKey(name: 'subject_id') required final String subjectId,
    @JsonKey(name: 'class_id') required final String classId,
    @JsonKey(name: 'subject_name') final String? subjectName,
    @JsonKey(name: 'class_name') final String? className,
    @JsonKey(name: 'curriculum_type') final String? curriculumType,
    final int? weekday,
    final String? period,
    final String? room,
  }) = _$TeacherAssignmentDtoImpl;
  const _TeacherAssignmentDto._() : super._();

  factory _TeacherAssignmentDto.fromJson(Map<String, dynamic> json) =
      _$TeacherAssignmentDtoImpl.fromJson;

  @override
  String get id;
  @override
  @JsonKey(name: 'staff_id')
  String get staffId;
  @override
  @JsonKey(name: 'subject_id')
  String get subjectId;
  @override
  @JsonKey(name: 'class_id')
  String get classId;
  @override
  @JsonKey(name: 'subject_name')
  String? get subjectName;
  @override
  @JsonKey(name: 'class_name')
  String? get className;
  @override
  @JsonKey(name: 'curriculum_type')
  String? get curriculumType;
  @override
  int? get weekday;
  @override
  String? get period;
  @override
  String? get room;

  /// Create a copy of TeacherAssignmentDto
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$TeacherAssignmentDtoImplCopyWith<_$TeacherAssignmentDtoImpl>
  get copyWith => throw _privateConstructorUsedError;
}
