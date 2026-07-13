// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'student_transfer.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

/// @nodoc
mixin _$StudentTransfer {
  String get id => throw _privateConstructorUsedError;
  String? get studentId => throw _privateConstructorUsedError;
  String get studentName => throw _privateConstructorUsedError;
  String get direction => throw _privateConstructorUsedError;
  String get branchName => throw _privateConstructorUsedError;
  DateTime get transferDate => throw _privateConstructorUsedError;
  String? get className => throw _privateConstructorUsedError;
  String? get notes => throw _privateConstructorUsedError;

  /// Transfer-IN only: false until the "Add" action finalises it.
  bool get finalized => throw _privateConstructorUsedError;

  /// Create a copy of StudentTransfer
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $StudentTransferCopyWith<StudentTransfer> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $StudentTransferCopyWith<$Res> {
  factory $StudentTransferCopyWith(
    StudentTransfer value,
    $Res Function(StudentTransfer) then,
  ) = _$StudentTransferCopyWithImpl<$Res, StudentTransfer>;
  @useResult
  $Res call({
    String id,
    String? studentId,
    String studentName,
    String direction,
    String branchName,
    DateTime transferDate,
    String? className,
    String? notes,
    bool finalized,
  });
}

/// @nodoc
class _$StudentTransferCopyWithImpl<$Res, $Val extends StudentTransfer>
    implements $StudentTransferCopyWith<$Res> {
  _$StudentTransferCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of StudentTransfer
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? studentId = freezed,
    Object? studentName = null,
    Object? direction = null,
    Object? branchName = null,
    Object? transferDate = null,
    Object? className = freezed,
    Object? notes = freezed,
    Object? finalized = null,
  }) {
    return _then(
      _value.copyWith(
            id: null == id
                ? _value.id
                : id // ignore: cast_nullable_to_non_nullable
                      as String,
            studentId: freezed == studentId
                ? _value.studentId
                : studentId // ignore: cast_nullable_to_non_nullable
                      as String?,
            studentName: null == studentName
                ? _value.studentName
                : studentName // ignore: cast_nullable_to_non_nullable
                      as String,
            direction: null == direction
                ? _value.direction
                : direction // ignore: cast_nullable_to_non_nullable
                      as String,
            branchName: null == branchName
                ? _value.branchName
                : branchName // ignore: cast_nullable_to_non_nullable
                      as String,
            transferDate: null == transferDate
                ? _value.transferDate
                : transferDate // ignore: cast_nullable_to_non_nullable
                      as DateTime,
            className: freezed == className
                ? _value.className
                : className // ignore: cast_nullable_to_non_nullable
                      as String?,
            notes: freezed == notes
                ? _value.notes
                : notes // ignore: cast_nullable_to_non_nullable
                      as String?,
            finalized: null == finalized
                ? _value.finalized
                : finalized // ignore: cast_nullable_to_non_nullable
                      as bool,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$StudentTransferImplCopyWith<$Res>
    implements $StudentTransferCopyWith<$Res> {
  factory _$$StudentTransferImplCopyWith(
    _$StudentTransferImpl value,
    $Res Function(_$StudentTransferImpl) then,
  ) = __$$StudentTransferImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String id,
    String? studentId,
    String studentName,
    String direction,
    String branchName,
    DateTime transferDate,
    String? className,
    String? notes,
    bool finalized,
  });
}

/// @nodoc
class __$$StudentTransferImplCopyWithImpl<$Res>
    extends _$StudentTransferCopyWithImpl<$Res, _$StudentTransferImpl>
    implements _$$StudentTransferImplCopyWith<$Res> {
  __$$StudentTransferImplCopyWithImpl(
    _$StudentTransferImpl _value,
    $Res Function(_$StudentTransferImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of StudentTransfer
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? studentId = freezed,
    Object? studentName = null,
    Object? direction = null,
    Object? branchName = null,
    Object? transferDate = null,
    Object? className = freezed,
    Object? notes = freezed,
    Object? finalized = null,
  }) {
    return _then(
      _$StudentTransferImpl(
        id: null == id
            ? _value.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String,
        studentId: freezed == studentId
            ? _value.studentId
            : studentId // ignore: cast_nullable_to_non_nullable
                  as String?,
        studentName: null == studentName
            ? _value.studentName
            : studentName // ignore: cast_nullable_to_non_nullable
                  as String,
        direction: null == direction
            ? _value.direction
            : direction // ignore: cast_nullable_to_non_nullable
                  as String,
        branchName: null == branchName
            ? _value.branchName
            : branchName // ignore: cast_nullable_to_non_nullable
                  as String,
        transferDate: null == transferDate
            ? _value.transferDate
            : transferDate // ignore: cast_nullable_to_non_nullable
                  as DateTime,
        className: freezed == className
            ? _value.className
            : className // ignore: cast_nullable_to_non_nullable
                  as String?,
        notes: freezed == notes
            ? _value.notes
            : notes // ignore: cast_nullable_to_non_nullable
                  as String?,
        finalized: null == finalized
            ? _value.finalized
            : finalized // ignore: cast_nullable_to_non_nullable
                  as bool,
      ),
    );
  }
}

/// @nodoc

class _$StudentTransferImpl implements _StudentTransfer {
  const _$StudentTransferImpl({
    required this.id,
    this.studentId,
    required this.studentName,
    required this.direction,
    required this.branchName,
    required this.transferDate,
    this.className,
    this.notes,
    this.finalized = true,
  });

  @override
  final String id;
  @override
  final String? studentId;
  @override
  final String studentName;
  @override
  final String direction;
  @override
  final String branchName;
  @override
  final DateTime transferDate;
  @override
  final String? className;
  @override
  final String? notes;

  /// Transfer-IN only: false until the "Add" action finalises it.
  @override
  @JsonKey()
  final bool finalized;

  @override
  String toString() {
    return 'StudentTransfer(id: $id, studentId: $studentId, studentName: $studentName, direction: $direction, branchName: $branchName, transferDate: $transferDate, className: $className, notes: $notes, finalized: $finalized)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$StudentTransferImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.studentId, studentId) ||
                other.studentId == studentId) &&
            (identical(other.studentName, studentName) ||
                other.studentName == studentName) &&
            (identical(other.direction, direction) ||
                other.direction == direction) &&
            (identical(other.branchName, branchName) ||
                other.branchName == branchName) &&
            (identical(other.transferDate, transferDate) ||
                other.transferDate == transferDate) &&
            (identical(other.className, className) ||
                other.className == className) &&
            (identical(other.notes, notes) || other.notes == notes) &&
            (identical(other.finalized, finalized) ||
                other.finalized == finalized));
  }

  @override
  int get hashCode => Object.hash(
    runtimeType,
    id,
    studentId,
    studentName,
    direction,
    branchName,
    transferDate,
    className,
    notes,
    finalized,
  );

  /// Create a copy of StudentTransfer
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$StudentTransferImplCopyWith<_$StudentTransferImpl> get copyWith =>
      __$$StudentTransferImplCopyWithImpl<_$StudentTransferImpl>(
        this,
        _$identity,
      );
}

abstract class _StudentTransfer implements StudentTransfer {
  const factory _StudentTransfer({
    required final String id,
    final String? studentId,
    required final String studentName,
    required final String direction,
    required final String branchName,
    required final DateTime transferDate,
    final String? className,
    final String? notes,
    final bool finalized,
  }) = _$StudentTransferImpl;

  @override
  String get id;
  @override
  String? get studentId;
  @override
  String get studentName;
  @override
  String get direction;
  @override
  String get branchName;
  @override
  DateTime get transferDate;
  @override
  String? get className;
  @override
  String? get notes;

  /// Transfer-IN only: false until the "Add" action finalises it.
  @override
  bool get finalized;

  /// Create a copy of StudentTransfer
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$StudentTransferImplCopyWith<_$StudentTransferImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
