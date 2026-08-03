// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'teacher_assignment.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

/// @nodoc
mixin _$TeacherAssignment {
  String get id => throw _privateConstructorUsedError;
  String get staffId => throw _privateConstructorUsedError;
  String get subjectId => throw _privateConstructorUsedError;
  String get subjectName => throw _privateConstructorUsedError;
  String get classId => throw _privateConstructorUsedError;
  String get className => throw _privateConstructorUsedError;
  String? get curriculumType => throw _privateConstructorUsedError;

  /// Timetable slot: ISO weekday (1 = Monday), period label, room.
  int? get weekday => throw _privateConstructorUsedError;
  String? get period => throw _privateConstructorUsedError;
  String? get room => throw _privateConstructorUsedError;

  /// Create a copy of TeacherAssignment
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $TeacherAssignmentCopyWith<TeacherAssignment> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $TeacherAssignmentCopyWith<$Res> {
  factory $TeacherAssignmentCopyWith(
    TeacherAssignment value,
    $Res Function(TeacherAssignment) then,
  ) = _$TeacherAssignmentCopyWithImpl<$Res, TeacherAssignment>;
  @useResult
  $Res call({
    String id,
    String staffId,
    String subjectId,
    String subjectName,
    String classId,
    String className,
    String? curriculumType,
    int? weekday,
    String? period,
    String? room,
  });
}

/// @nodoc
class _$TeacherAssignmentCopyWithImpl<$Res, $Val extends TeacherAssignment>
    implements $TeacherAssignmentCopyWith<$Res> {
  _$TeacherAssignmentCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of TeacherAssignment
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? staffId = null,
    Object? subjectId = null,
    Object? subjectName = null,
    Object? classId = null,
    Object? className = null,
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
            subjectName: null == subjectName
                ? _value.subjectName
                : subjectName // ignore: cast_nullable_to_non_nullable
                      as String,
            classId: null == classId
                ? _value.classId
                : classId // ignore: cast_nullable_to_non_nullable
                      as String,
            className: null == className
                ? _value.className
                : className // ignore: cast_nullable_to_non_nullable
                      as String,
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
abstract class _$$TeacherAssignmentImplCopyWith<$Res>
    implements $TeacherAssignmentCopyWith<$Res> {
  factory _$$TeacherAssignmentImplCopyWith(
    _$TeacherAssignmentImpl value,
    $Res Function(_$TeacherAssignmentImpl) then,
  ) = __$$TeacherAssignmentImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String id,
    String staffId,
    String subjectId,
    String subjectName,
    String classId,
    String className,
    String? curriculumType,
    int? weekday,
    String? period,
    String? room,
  });
}

/// @nodoc
class __$$TeacherAssignmentImplCopyWithImpl<$Res>
    extends _$TeacherAssignmentCopyWithImpl<$Res, _$TeacherAssignmentImpl>
    implements _$$TeacherAssignmentImplCopyWith<$Res> {
  __$$TeacherAssignmentImplCopyWithImpl(
    _$TeacherAssignmentImpl _value,
    $Res Function(_$TeacherAssignmentImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of TeacherAssignment
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? staffId = null,
    Object? subjectId = null,
    Object? subjectName = null,
    Object? classId = null,
    Object? className = null,
    Object? curriculumType = freezed,
    Object? weekday = freezed,
    Object? period = freezed,
    Object? room = freezed,
  }) {
    return _then(
      _$TeacherAssignmentImpl(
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
        subjectName: null == subjectName
            ? _value.subjectName
            : subjectName // ignore: cast_nullable_to_non_nullable
                  as String,
        classId: null == classId
            ? _value.classId
            : classId // ignore: cast_nullable_to_non_nullable
                  as String,
        className: null == className
            ? _value.className
            : className // ignore: cast_nullable_to_non_nullable
                  as String,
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

class _$TeacherAssignmentImpl extends _TeacherAssignment {
  const _$TeacherAssignmentImpl({
    required this.id,
    required this.staffId,
    required this.subjectId,
    required this.subjectName,
    required this.classId,
    required this.className,
    this.curriculumType,
    this.weekday,
    this.period,
    this.room,
  }) : super._();

  @override
  final String id;
  @override
  final String staffId;
  @override
  final String subjectId;
  @override
  final String subjectName;
  @override
  final String classId;
  @override
  final String className;
  @override
  final String? curriculumType;

  /// Timetable slot: ISO weekday (1 = Monday), period label, room.
  @override
  final int? weekday;
  @override
  final String? period;
  @override
  final String? room;

  @override
  String toString() {
    return 'TeacherAssignment(id: $id, staffId: $staffId, subjectId: $subjectId, subjectName: $subjectName, classId: $classId, className: $className, curriculumType: $curriculumType, weekday: $weekday, period: $period, room: $room)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$TeacherAssignmentImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.staffId, staffId) || other.staffId == staffId) &&
            (identical(other.subjectId, subjectId) ||
                other.subjectId == subjectId) &&
            (identical(other.subjectName, subjectName) ||
                other.subjectName == subjectName) &&
            (identical(other.classId, classId) || other.classId == classId) &&
            (identical(other.className, className) ||
                other.className == className) &&
            (identical(other.curriculumType, curriculumType) ||
                other.curriculumType == curriculumType) &&
            (identical(other.weekday, weekday) || other.weekday == weekday) &&
            (identical(other.period, period) || other.period == period) &&
            (identical(other.room, room) || other.room == room));
  }

  @override
  int get hashCode => Object.hash(
    runtimeType,
    id,
    staffId,
    subjectId,
    subjectName,
    classId,
    className,
    curriculumType,
    weekday,
    period,
    room,
  );

  /// Create a copy of TeacherAssignment
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$TeacherAssignmentImplCopyWith<_$TeacherAssignmentImpl> get copyWith =>
      __$$TeacherAssignmentImplCopyWithImpl<_$TeacherAssignmentImpl>(
        this,
        _$identity,
      );
}

abstract class _TeacherAssignment extends TeacherAssignment {
  const factory _TeacherAssignment({
    required final String id,
    required final String staffId,
    required final String subjectId,
    required final String subjectName,
    required final String classId,
    required final String className,
    final String? curriculumType,
    final int? weekday,
    final String? period,
    final String? room,
  }) = _$TeacherAssignmentImpl;
  const _TeacherAssignment._() : super._();

  @override
  String get id;
  @override
  String get staffId;
  @override
  String get subjectId;
  @override
  String get subjectName;
  @override
  String get classId;
  @override
  String get className;
  @override
  String? get curriculumType;

  /// Timetable slot: ISO weekday (1 = Monday), period label, room.
  @override
  int? get weekday;
  @override
  String? get period;
  @override
  String? get room;

  /// Create a copy of TeacherAssignment
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$TeacherAssignmentImplCopyWith<_$TeacherAssignmentImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
