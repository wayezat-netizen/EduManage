// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'scholarship.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

/// @nodoc
mixin _$Scholarship {
  String get id => throw _privateConstructorUsedError;
  String get schoolId => throw _privateConstructorUsedError;
  String get studentId => throw _privateConstructorUsedError;
  String get studentName => throw _privateConstructorUsedError;
  String get className => throw _privateConstructorUsedError;
  ScholarshipType get type => throw _privateConstructorUsedError;
  ScholarshipScope get scope => throw _privateConstructorUsedError;

  /// Percentage discount (0..100). Mutually exclusive with [amount].
  double? get percentage => throw _privateConstructorUsedError;

  /// Flat discount amount. Mutually exclusive with [percentage].
  double? get amount => throw _privateConstructorUsedError;
  String get status => throw _privateConstructorUsedError;
  DateTime get awardedDate => throw _privateConstructorUsedError;

  /// Create a copy of Scholarship
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $ScholarshipCopyWith<Scholarship> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $ScholarshipCopyWith<$Res> {
  factory $ScholarshipCopyWith(
    Scholarship value,
    $Res Function(Scholarship) then,
  ) = _$ScholarshipCopyWithImpl<$Res, Scholarship>;
  @useResult
  $Res call({
    String id,
    String schoolId,
    String studentId,
    String studentName,
    String className,
    ScholarshipType type,
    ScholarshipScope scope,
    double? percentage,
    double? amount,
    String status,
    DateTime awardedDate,
  });
}

/// @nodoc
class _$ScholarshipCopyWithImpl<$Res, $Val extends Scholarship>
    implements $ScholarshipCopyWith<$Res> {
  _$ScholarshipCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of Scholarship
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? schoolId = null,
    Object? studentId = null,
    Object? studentName = null,
    Object? className = null,
    Object? type = null,
    Object? scope = null,
    Object? percentage = freezed,
    Object? amount = freezed,
    Object? status = null,
    Object? awardedDate = null,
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
            studentId: null == studentId
                ? _value.studentId
                : studentId // ignore: cast_nullable_to_non_nullable
                      as String,
            studentName: null == studentName
                ? _value.studentName
                : studentName // ignore: cast_nullable_to_non_nullable
                      as String,
            className: null == className
                ? _value.className
                : className // ignore: cast_nullable_to_non_nullable
                      as String,
            type: null == type
                ? _value.type
                : type // ignore: cast_nullable_to_non_nullable
                      as ScholarshipType,
            scope: null == scope
                ? _value.scope
                : scope // ignore: cast_nullable_to_non_nullable
                      as ScholarshipScope,
            percentage: freezed == percentage
                ? _value.percentage
                : percentage // ignore: cast_nullable_to_non_nullable
                      as double?,
            amount: freezed == amount
                ? _value.amount
                : amount // ignore: cast_nullable_to_non_nullable
                      as double?,
            status: null == status
                ? _value.status
                : status // ignore: cast_nullable_to_non_nullable
                      as String,
            awardedDate: null == awardedDate
                ? _value.awardedDate
                : awardedDate // ignore: cast_nullable_to_non_nullable
                      as DateTime,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$ScholarshipImplCopyWith<$Res>
    implements $ScholarshipCopyWith<$Res> {
  factory _$$ScholarshipImplCopyWith(
    _$ScholarshipImpl value,
    $Res Function(_$ScholarshipImpl) then,
  ) = __$$ScholarshipImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String id,
    String schoolId,
    String studentId,
    String studentName,
    String className,
    ScholarshipType type,
    ScholarshipScope scope,
    double? percentage,
    double? amount,
    String status,
    DateTime awardedDate,
  });
}

/// @nodoc
class __$$ScholarshipImplCopyWithImpl<$Res>
    extends _$ScholarshipCopyWithImpl<$Res, _$ScholarshipImpl>
    implements _$$ScholarshipImplCopyWith<$Res> {
  __$$ScholarshipImplCopyWithImpl(
    _$ScholarshipImpl _value,
    $Res Function(_$ScholarshipImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of Scholarship
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? schoolId = null,
    Object? studentId = null,
    Object? studentName = null,
    Object? className = null,
    Object? type = null,
    Object? scope = null,
    Object? percentage = freezed,
    Object? amount = freezed,
    Object? status = null,
    Object? awardedDate = null,
  }) {
    return _then(
      _$ScholarshipImpl(
        id: null == id
            ? _value.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String,
        schoolId: null == schoolId
            ? _value.schoolId
            : schoolId // ignore: cast_nullable_to_non_nullable
                  as String,
        studentId: null == studentId
            ? _value.studentId
            : studentId // ignore: cast_nullable_to_non_nullable
                  as String,
        studentName: null == studentName
            ? _value.studentName
            : studentName // ignore: cast_nullable_to_non_nullable
                  as String,
        className: null == className
            ? _value.className
            : className // ignore: cast_nullable_to_non_nullable
                  as String,
        type: null == type
            ? _value.type
            : type // ignore: cast_nullable_to_non_nullable
                  as ScholarshipType,
        scope: null == scope
            ? _value.scope
            : scope // ignore: cast_nullable_to_non_nullable
                  as ScholarshipScope,
        percentage: freezed == percentage
            ? _value.percentage
            : percentage // ignore: cast_nullable_to_non_nullable
                  as double?,
        amount: freezed == amount
            ? _value.amount
            : amount // ignore: cast_nullable_to_non_nullable
                  as double?,
        status: null == status
            ? _value.status
            : status // ignore: cast_nullable_to_non_nullable
                  as String,
        awardedDate: null == awardedDate
            ? _value.awardedDate
            : awardedDate // ignore: cast_nullable_to_non_nullable
                  as DateTime,
      ),
    );
  }
}

/// @nodoc

class _$ScholarshipImpl extends _Scholarship {
  const _$ScholarshipImpl({
    required this.id,
    required this.schoolId,
    required this.studentId,
    required this.studentName,
    required this.className,
    required this.type,
    required this.scope,
    this.percentage,
    this.amount,
    required this.status,
    required this.awardedDate,
  }) : super._();

  @override
  final String id;
  @override
  final String schoolId;
  @override
  final String studentId;
  @override
  final String studentName;
  @override
  final String className;
  @override
  final ScholarshipType type;
  @override
  final ScholarshipScope scope;

  /// Percentage discount (0..100). Mutually exclusive with [amount].
  @override
  final double? percentage;

  /// Flat discount amount. Mutually exclusive with [percentage].
  @override
  final double? amount;
  @override
  final String status;
  @override
  final DateTime awardedDate;

  @override
  String toString() {
    return 'Scholarship(id: $id, schoolId: $schoolId, studentId: $studentId, studentName: $studentName, className: $className, type: $type, scope: $scope, percentage: $percentage, amount: $amount, status: $status, awardedDate: $awardedDate)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$ScholarshipImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.schoolId, schoolId) ||
                other.schoolId == schoolId) &&
            (identical(other.studentId, studentId) ||
                other.studentId == studentId) &&
            (identical(other.studentName, studentName) ||
                other.studentName == studentName) &&
            (identical(other.className, className) ||
                other.className == className) &&
            (identical(other.type, type) || other.type == type) &&
            (identical(other.scope, scope) || other.scope == scope) &&
            (identical(other.percentage, percentage) ||
                other.percentage == percentage) &&
            (identical(other.amount, amount) || other.amount == amount) &&
            (identical(other.status, status) || other.status == status) &&
            (identical(other.awardedDate, awardedDate) ||
                other.awardedDate == awardedDate));
  }

  @override
  int get hashCode => Object.hash(
    runtimeType,
    id,
    schoolId,
    studentId,
    studentName,
    className,
    type,
    scope,
    percentage,
    amount,
    status,
    awardedDate,
  );

  /// Create a copy of Scholarship
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$ScholarshipImplCopyWith<_$ScholarshipImpl> get copyWith =>
      __$$ScholarshipImplCopyWithImpl<_$ScholarshipImpl>(this, _$identity);
}

abstract class _Scholarship extends Scholarship {
  const factory _Scholarship({
    required final String id,
    required final String schoolId,
    required final String studentId,
    required final String studentName,
    required final String className,
    required final ScholarshipType type,
    required final ScholarshipScope scope,
    final double? percentage,
    final double? amount,
    required final String status,
    required final DateTime awardedDate,
  }) = _$ScholarshipImpl;
  const _Scholarship._() : super._();

  @override
  String get id;
  @override
  String get schoolId;
  @override
  String get studentId;
  @override
  String get studentName;
  @override
  String get className;
  @override
  ScholarshipType get type;
  @override
  ScholarshipScope get scope;

  /// Percentage discount (0..100). Mutually exclusive with [amount].
  @override
  double? get percentage;

  /// Flat discount amount. Mutually exclusive with [percentage].
  @override
  double? get amount;
  @override
  String get status;
  @override
  DateTime get awardedDate;

  /// Create a copy of Scholarship
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$ScholarshipImplCopyWith<_$ScholarshipImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
