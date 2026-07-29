// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'finance_summary.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

/// @nodoc
mixin _$FinanceSummary {
  double get expected => throw _privateConstructorUsedError;
  double get collected => throw _privateConstructorUsedError;
  double get pending => throw _privateConstructorUsedError;
  int get defaulters => throw _privateConstructorUsedError;

  /// Of [pending], how much is already past its due date.
  double get overdue => throw _privateConstructorUsedError;

  /// Debt rolled forward from an earlier challan and still sitting in
  /// [pending]. Reported separately because "this month's fees" and "last
  /// month's shortfall" are different conversations with a guardian.
  double get arrears => throw _privateConstructorUsedError;

  /// Challans that have taken some money but are not settled.
  int get partiallyPaid => throw _privateConstructorUsedError;

  /// Create a copy of FinanceSummary
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $FinanceSummaryCopyWith<FinanceSummary> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $FinanceSummaryCopyWith<$Res> {
  factory $FinanceSummaryCopyWith(
    FinanceSummary value,
    $Res Function(FinanceSummary) then,
  ) = _$FinanceSummaryCopyWithImpl<$Res, FinanceSummary>;
  @useResult
  $Res call({
    double expected,
    double collected,
    double pending,
    int defaulters,
    double overdue,
    double arrears,
    int partiallyPaid,
  });
}

/// @nodoc
class _$FinanceSummaryCopyWithImpl<$Res, $Val extends FinanceSummary>
    implements $FinanceSummaryCopyWith<$Res> {
  _$FinanceSummaryCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of FinanceSummary
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? expected = null,
    Object? collected = null,
    Object? pending = null,
    Object? defaulters = null,
    Object? overdue = null,
    Object? arrears = null,
    Object? partiallyPaid = null,
  }) {
    return _then(
      _value.copyWith(
            expected: null == expected
                ? _value.expected
                : expected // ignore: cast_nullable_to_non_nullable
                      as double,
            collected: null == collected
                ? _value.collected
                : collected // ignore: cast_nullable_to_non_nullable
                      as double,
            pending: null == pending
                ? _value.pending
                : pending // ignore: cast_nullable_to_non_nullable
                      as double,
            defaulters: null == defaulters
                ? _value.defaulters
                : defaulters // ignore: cast_nullable_to_non_nullable
                      as int,
            overdue: null == overdue
                ? _value.overdue
                : overdue // ignore: cast_nullable_to_non_nullable
                      as double,
            arrears: null == arrears
                ? _value.arrears
                : arrears // ignore: cast_nullable_to_non_nullable
                      as double,
            partiallyPaid: null == partiallyPaid
                ? _value.partiallyPaid
                : partiallyPaid // ignore: cast_nullable_to_non_nullable
                      as int,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$FinanceSummaryImplCopyWith<$Res>
    implements $FinanceSummaryCopyWith<$Res> {
  factory _$$FinanceSummaryImplCopyWith(
    _$FinanceSummaryImpl value,
    $Res Function(_$FinanceSummaryImpl) then,
  ) = __$$FinanceSummaryImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    double expected,
    double collected,
    double pending,
    int defaulters,
    double overdue,
    double arrears,
    int partiallyPaid,
  });
}

/// @nodoc
class __$$FinanceSummaryImplCopyWithImpl<$Res>
    extends _$FinanceSummaryCopyWithImpl<$Res, _$FinanceSummaryImpl>
    implements _$$FinanceSummaryImplCopyWith<$Res> {
  __$$FinanceSummaryImplCopyWithImpl(
    _$FinanceSummaryImpl _value,
    $Res Function(_$FinanceSummaryImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of FinanceSummary
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? expected = null,
    Object? collected = null,
    Object? pending = null,
    Object? defaulters = null,
    Object? overdue = null,
    Object? arrears = null,
    Object? partiallyPaid = null,
  }) {
    return _then(
      _$FinanceSummaryImpl(
        expected: null == expected
            ? _value.expected
            : expected // ignore: cast_nullable_to_non_nullable
                  as double,
        collected: null == collected
            ? _value.collected
            : collected // ignore: cast_nullable_to_non_nullable
                  as double,
        pending: null == pending
            ? _value.pending
            : pending // ignore: cast_nullable_to_non_nullable
                  as double,
        defaulters: null == defaulters
            ? _value.defaulters
            : defaulters // ignore: cast_nullable_to_non_nullable
                  as int,
        overdue: null == overdue
            ? _value.overdue
            : overdue // ignore: cast_nullable_to_non_nullable
                  as double,
        arrears: null == arrears
            ? _value.arrears
            : arrears // ignore: cast_nullable_to_non_nullable
                  as double,
        partiallyPaid: null == partiallyPaid
            ? _value.partiallyPaid
            : partiallyPaid // ignore: cast_nullable_to_non_nullable
                  as int,
      ),
    );
  }
}

/// @nodoc

class _$FinanceSummaryImpl extends _FinanceSummary {
  const _$FinanceSummaryImpl({
    required this.expected,
    required this.collected,
    required this.pending,
    required this.defaulters,
    this.overdue = 0,
    this.arrears = 0,
    this.partiallyPaid = 0,
  }) : super._();

  @override
  final double expected;
  @override
  final double collected;
  @override
  final double pending;
  @override
  final int defaulters;

  /// Of [pending], how much is already past its due date.
  @override
  @JsonKey()
  final double overdue;

  /// Debt rolled forward from an earlier challan and still sitting in
  /// [pending]. Reported separately because "this month's fees" and "last
  /// month's shortfall" are different conversations with a guardian.
  @override
  @JsonKey()
  final double arrears;

  /// Challans that have taken some money but are not settled.
  @override
  @JsonKey()
  final int partiallyPaid;

  @override
  String toString() {
    return 'FinanceSummary(expected: $expected, collected: $collected, pending: $pending, defaulters: $defaulters, overdue: $overdue, arrears: $arrears, partiallyPaid: $partiallyPaid)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$FinanceSummaryImpl &&
            (identical(other.expected, expected) ||
                other.expected == expected) &&
            (identical(other.collected, collected) ||
                other.collected == collected) &&
            (identical(other.pending, pending) || other.pending == pending) &&
            (identical(other.defaulters, defaulters) ||
                other.defaulters == defaulters) &&
            (identical(other.overdue, overdue) || other.overdue == overdue) &&
            (identical(other.arrears, arrears) || other.arrears == arrears) &&
            (identical(other.partiallyPaid, partiallyPaid) ||
                other.partiallyPaid == partiallyPaid));
  }

  @override
  int get hashCode => Object.hash(
    runtimeType,
    expected,
    collected,
    pending,
    defaulters,
    overdue,
    arrears,
    partiallyPaid,
  );

  /// Create a copy of FinanceSummary
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$FinanceSummaryImplCopyWith<_$FinanceSummaryImpl> get copyWith =>
      __$$FinanceSummaryImplCopyWithImpl<_$FinanceSummaryImpl>(
        this,
        _$identity,
      );
}

abstract class _FinanceSummary extends FinanceSummary {
  const factory _FinanceSummary({
    required final double expected,
    required final double collected,
    required final double pending,
    required final int defaulters,
    final double overdue,
    final double arrears,
    final int partiallyPaid,
  }) = _$FinanceSummaryImpl;
  const _FinanceSummary._() : super._();

  @override
  double get expected;
  @override
  double get collected;
  @override
  double get pending;
  @override
  int get defaulters;

  /// Of [pending], how much is already past its due date.
  @override
  double get overdue;

  /// Debt rolled forward from an earlier challan and still sitting in
  /// [pending]. Reported separately because "this month's fees" and "last
  /// month's shortfall" are different conversations with a guardian.
  @override
  double get arrears;

  /// Challans that have taken some money but are not settled.
  @override
  int get partiallyPaid;

  /// Create a copy of FinanceSummary
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$FinanceSummaryImplCopyWith<_$FinanceSummaryImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
