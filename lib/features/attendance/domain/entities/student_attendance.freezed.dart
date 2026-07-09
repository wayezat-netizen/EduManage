// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'student_attendance.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

/// @nodoc
mixin _$StudentAttendance {
  String get studentId => throw _privateConstructorUsedError;
  String get studentName => throw _privateConstructorUsedError;
  String get rollNo => throw _privateConstructorUsedError;
  String get status => throw _privateConstructorUsedError;
  String? get remarks => throw _privateConstructorUsedError;

  /// Create a copy of StudentAttendance
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $StudentAttendanceCopyWith<StudentAttendance> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $StudentAttendanceCopyWith<$Res> {
  factory $StudentAttendanceCopyWith(
    StudentAttendance value,
    $Res Function(StudentAttendance) then,
  ) = _$StudentAttendanceCopyWithImpl<$Res, StudentAttendance>;
  @useResult
  $Res call({
    String studentId,
    String studentName,
    String rollNo,
    String status,
    String? remarks,
  });
}

/// @nodoc
class _$StudentAttendanceCopyWithImpl<$Res, $Val extends StudentAttendance>
    implements $StudentAttendanceCopyWith<$Res> {
  _$StudentAttendanceCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of StudentAttendance
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? studentId = null,
    Object? studentName = null,
    Object? rollNo = null,
    Object? status = null,
    Object? remarks = freezed,
  }) {
    return _then(
      _value.copyWith(
            studentId: null == studentId
                ? _value.studentId
                : studentId // ignore: cast_nullable_to_non_nullable
                      as String,
            studentName: null == studentName
                ? _value.studentName
                : studentName // ignore: cast_nullable_to_non_nullable
                      as String,
            rollNo: null == rollNo
                ? _value.rollNo
                : rollNo // ignore: cast_nullable_to_non_nullable
                      as String,
            status: null == status
                ? _value.status
                : status // ignore: cast_nullable_to_non_nullable
                      as String,
            remarks: freezed == remarks
                ? _value.remarks
                : remarks // ignore: cast_nullable_to_non_nullable
                      as String?,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$StudentAttendanceImplCopyWith<$Res>
    implements $StudentAttendanceCopyWith<$Res> {
  factory _$$StudentAttendanceImplCopyWith(
    _$StudentAttendanceImpl value,
    $Res Function(_$StudentAttendanceImpl) then,
  ) = __$$StudentAttendanceImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String studentId,
    String studentName,
    String rollNo,
    String status,
    String? remarks,
  });
}

/// @nodoc
class __$$StudentAttendanceImplCopyWithImpl<$Res>
    extends _$StudentAttendanceCopyWithImpl<$Res, _$StudentAttendanceImpl>
    implements _$$StudentAttendanceImplCopyWith<$Res> {
  __$$StudentAttendanceImplCopyWithImpl(
    _$StudentAttendanceImpl _value,
    $Res Function(_$StudentAttendanceImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of StudentAttendance
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? studentId = null,
    Object? studentName = null,
    Object? rollNo = null,
    Object? status = null,
    Object? remarks = freezed,
  }) {
    return _then(
      _$StudentAttendanceImpl(
        studentId: null == studentId
            ? _value.studentId
            : studentId // ignore: cast_nullable_to_non_nullable
                  as String,
        studentName: null == studentName
            ? _value.studentName
            : studentName // ignore: cast_nullable_to_non_nullable
                  as String,
        rollNo: null == rollNo
            ? _value.rollNo
            : rollNo // ignore: cast_nullable_to_non_nullable
                  as String,
        status: null == status
            ? _value.status
            : status // ignore: cast_nullable_to_non_nullable
                  as String,
        remarks: freezed == remarks
            ? _value.remarks
            : remarks // ignore: cast_nullable_to_non_nullable
                  as String?,
      ),
    );
  }
}

/// @nodoc

class _$StudentAttendanceImpl implements _StudentAttendance {
  const _$StudentAttendanceImpl({
    required this.studentId,
    required this.studentName,
    required this.rollNo,
    required this.status,
    this.remarks,
  });

  @override
  final String studentId;
  @override
  final String studentName;
  @override
  final String rollNo;
  @override
  final String status;
  @override
  final String? remarks;

  @override
  String toString() {
    return 'StudentAttendance(studentId: $studentId, studentName: $studentName, rollNo: $rollNo, status: $status, remarks: $remarks)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$StudentAttendanceImpl &&
            (identical(other.studentId, studentId) ||
                other.studentId == studentId) &&
            (identical(other.studentName, studentName) ||
                other.studentName == studentName) &&
            (identical(other.rollNo, rollNo) || other.rollNo == rollNo) &&
            (identical(other.status, status) || other.status == status) &&
            (identical(other.remarks, remarks) || other.remarks == remarks));
  }

  @override
  int get hashCode =>
      Object.hash(runtimeType, studentId, studentName, rollNo, status, remarks);

  /// Create a copy of StudentAttendance
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$StudentAttendanceImplCopyWith<_$StudentAttendanceImpl> get copyWith =>
      __$$StudentAttendanceImplCopyWithImpl<_$StudentAttendanceImpl>(
        this,
        _$identity,
      );
}

abstract class _StudentAttendance implements StudentAttendance {
  const factory _StudentAttendance({
    required final String studentId,
    required final String studentName,
    required final String rollNo,
    required final String status,
    final String? remarks,
  }) = _$StudentAttendanceImpl;

  @override
  String get studentId;
  @override
  String get studentName;
  @override
  String get rollNo;
  @override
  String get status;
  @override
  String? get remarks;

  /// Create a copy of StudentAttendance
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$StudentAttendanceImplCopyWith<_$StudentAttendanceImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
