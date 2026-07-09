// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'student_dashboard_summary.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

/// @nodoc
mixin _$StudentDashboardSummary {
  double get attendancePct => throw _privateConstructorUsedError;
  double get feesDue => throw _privateConstructorUsedError;
  int get unreadNotices => throw _privateConstructorUsedError;
  int get classesToday => throw _privateConstructorUsedError;
  String? get nextClass => throw _privateConstructorUsedError;

  /// Create a copy of StudentDashboardSummary
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $StudentDashboardSummaryCopyWith<StudentDashboardSummary> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $StudentDashboardSummaryCopyWith<$Res> {
  factory $StudentDashboardSummaryCopyWith(
    StudentDashboardSummary value,
    $Res Function(StudentDashboardSummary) then,
  ) = _$StudentDashboardSummaryCopyWithImpl<$Res, StudentDashboardSummary>;
  @useResult
  $Res call({
    double attendancePct,
    double feesDue,
    int unreadNotices,
    int classesToday,
    String? nextClass,
  });
}

/// @nodoc
class _$StudentDashboardSummaryCopyWithImpl<
  $Res,
  $Val extends StudentDashboardSummary
>
    implements $StudentDashboardSummaryCopyWith<$Res> {
  _$StudentDashboardSummaryCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of StudentDashboardSummary
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? attendancePct = null,
    Object? feesDue = null,
    Object? unreadNotices = null,
    Object? classesToday = null,
    Object? nextClass = freezed,
  }) {
    return _then(
      _value.copyWith(
            attendancePct: null == attendancePct
                ? _value.attendancePct
                : attendancePct // ignore: cast_nullable_to_non_nullable
                      as double,
            feesDue: null == feesDue
                ? _value.feesDue
                : feesDue // ignore: cast_nullable_to_non_nullable
                      as double,
            unreadNotices: null == unreadNotices
                ? _value.unreadNotices
                : unreadNotices // ignore: cast_nullable_to_non_nullable
                      as int,
            classesToday: null == classesToday
                ? _value.classesToday
                : classesToday // ignore: cast_nullable_to_non_nullable
                      as int,
            nextClass: freezed == nextClass
                ? _value.nextClass
                : nextClass // ignore: cast_nullable_to_non_nullable
                      as String?,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$StudentDashboardSummaryImplCopyWith<$Res>
    implements $StudentDashboardSummaryCopyWith<$Res> {
  factory _$$StudentDashboardSummaryImplCopyWith(
    _$StudentDashboardSummaryImpl value,
    $Res Function(_$StudentDashboardSummaryImpl) then,
  ) = __$$StudentDashboardSummaryImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    double attendancePct,
    double feesDue,
    int unreadNotices,
    int classesToday,
    String? nextClass,
  });
}

/// @nodoc
class __$$StudentDashboardSummaryImplCopyWithImpl<$Res>
    extends
        _$StudentDashboardSummaryCopyWithImpl<
          $Res,
          _$StudentDashboardSummaryImpl
        >
    implements _$$StudentDashboardSummaryImplCopyWith<$Res> {
  __$$StudentDashboardSummaryImplCopyWithImpl(
    _$StudentDashboardSummaryImpl _value,
    $Res Function(_$StudentDashboardSummaryImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of StudentDashboardSummary
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? attendancePct = null,
    Object? feesDue = null,
    Object? unreadNotices = null,
    Object? classesToday = null,
    Object? nextClass = freezed,
  }) {
    return _then(
      _$StudentDashboardSummaryImpl(
        attendancePct: null == attendancePct
            ? _value.attendancePct
            : attendancePct // ignore: cast_nullable_to_non_nullable
                  as double,
        feesDue: null == feesDue
            ? _value.feesDue
            : feesDue // ignore: cast_nullable_to_non_nullable
                  as double,
        unreadNotices: null == unreadNotices
            ? _value.unreadNotices
            : unreadNotices // ignore: cast_nullable_to_non_nullable
                  as int,
        classesToday: null == classesToday
            ? _value.classesToday
            : classesToday // ignore: cast_nullable_to_non_nullable
                  as int,
        nextClass: freezed == nextClass
            ? _value.nextClass
            : nextClass // ignore: cast_nullable_to_non_nullable
                  as String?,
      ),
    );
  }
}

/// @nodoc

class _$StudentDashboardSummaryImpl extends _StudentDashboardSummary {
  const _$StudentDashboardSummaryImpl({
    required this.attendancePct,
    required this.feesDue,
    required this.unreadNotices,
    required this.classesToday,
    this.nextClass,
  }) : super._();

  @override
  final double attendancePct;
  @override
  final double feesDue;
  @override
  final int unreadNotices;
  @override
  final int classesToday;
  @override
  final String? nextClass;

  @override
  String toString() {
    return 'StudentDashboardSummary(attendancePct: $attendancePct, feesDue: $feesDue, unreadNotices: $unreadNotices, classesToday: $classesToday, nextClass: $nextClass)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$StudentDashboardSummaryImpl &&
            (identical(other.attendancePct, attendancePct) ||
                other.attendancePct == attendancePct) &&
            (identical(other.feesDue, feesDue) || other.feesDue == feesDue) &&
            (identical(other.unreadNotices, unreadNotices) ||
                other.unreadNotices == unreadNotices) &&
            (identical(other.classesToday, classesToday) ||
                other.classesToday == classesToday) &&
            (identical(other.nextClass, nextClass) ||
                other.nextClass == nextClass));
  }

  @override
  int get hashCode => Object.hash(
    runtimeType,
    attendancePct,
    feesDue,
    unreadNotices,
    classesToday,
    nextClass,
  );

  /// Create a copy of StudentDashboardSummary
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$StudentDashboardSummaryImplCopyWith<_$StudentDashboardSummaryImpl>
  get copyWith =>
      __$$StudentDashboardSummaryImplCopyWithImpl<
        _$StudentDashboardSummaryImpl
      >(this, _$identity);
}

abstract class _StudentDashboardSummary extends StudentDashboardSummary {
  const factory _StudentDashboardSummary({
    required final double attendancePct,
    required final double feesDue,
    required final int unreadNotices,
    required final int classesToday,
    final String? nextClass,
  }) = _$StudentDashboardSummaryImpl;
  const _StudentDashboardSummary._() : super._();

  @override
  double get attendancePct;
  @override
  double get feesDue;
  @override
  int get unreadNotices;
  @override
  int get classesToday;
  @override
  String? get nextClass;

  /// Create a copy of StudentDashboardSummary
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$StudentDashboardSummaryImplCopyWith<_$StudentDashboardSummaryImpl>
  get copyWith => throw _privateConstructorUsedError;
}
