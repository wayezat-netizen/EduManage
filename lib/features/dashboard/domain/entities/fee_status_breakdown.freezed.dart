// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'fee_status_breakdown.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

/// @nodoc
mixin _$FeeStatusBreakdown {
  int get paidCount => throw _privateConstructorUsedError;
  int get pendingCount => throw _privateConstructorUsedError;
  int get overdueCount => throw _privateConstructorUsedError;

  /// Create a copy of FeeStatusBreakdown
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $FeeStatusBreakdownCopyWith<FeeStatusBreakdown> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $FeeStatusBreakdownCopyWith<$Res> {
  factory $FeeStatusBreakdownCopyWith(
    FeeStatusBreakdown value,
    $Res Function(FeeStatusBreakdown) then,
  ) = _$FeeStatusBreakdownCopyWithImpl<$Res, FeeStatusBreakdown>;
  @useResult
  $Res call({int paidCount, int pendingCount, int overdueCount});
}

/// @nodoc
class _$FeeStatusBreakdownCopyWithImpl<$Res, $Val extends FeeStatusBreakdown>
    implements $FeeStatusBreakdownCopyWith<$Res> {
  _$FeeStatusBreakdownCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of FeeStatusBreakdown
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? paidCount = null,
    Object? pendingCount = null,
    Object? overdueCount = null,
  }) {
    return _then(
      _value.copyWith(
            paidCount: null == paidCount
                ? _value.paidCount
                : paidCount // ignore: cast_nullable_to_non_nullable
                      as int,
            pendingCount: null == pendingCount
                ? _value.pendingCount
                : pendingCount // ignore: cast_nullable_to_non_nullable
                      as int,
            overdueCount: null == overdueCount
                ? _value.overdueCount
                : overdueCount // ignore: cast_nullable_to_non_nullable
                      as int,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$FeeStatusBreakdownImplCopyWith<$Res>
    implements $FeeStatusBreakdownCopyWith<$Res> {
  factory _$$FeeStatusBreakdownImplCopyWith(
    _$FeeStatusBreakdownImpl value,
    $Res Function(_$FeeStatusBreakdownImpl) then,
  ) = __$$FeeStatusBreakdownImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({int paidCount, int pendingCount, int overdueCount});
}

/// @nodoc
class __$$FeeStatusBreakdownImplCopyWithImpl<$Res>
    extends _$FeeStatusBreakdownCopyWithImpl<$Res, _$FeeStatusBreakdownImpl>
    implements _$$FeeStatusBreakdownImplCopyWith<$Res> {
  __$$FeeStatusBreakdownImplCopyWithImpl(
    _$FeeStatusBreakdownImpl _value,
    $Res Function(_$FeeStatusBreakdownImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of FeeStatusBreakdown
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? paidCount = null,
    Object? pendingCount = null,
    Object? overdueCount = null,
  }) {
    return _then(
      _$FeeStatusBreakdownImpl(
        paidCount: null == paidCount
            ? _value.paidCount
            : paidCount // ignore: cast_nullable_to_non_nullable
                  as int,
        pendingCount: null == pendingCount
            ? _value.pendingCount
            : pendingCount // ignore: cast_nullable_to_non_nullable
                  as int,
        overdueCount: null == overdueCount
            ? _value.overdueCount
            : overdueCount // ignore: cast_nullable_to_non_nullable
                  as int,
      ),
    );
  }
}

/// @nodoc

class _$FeeStatusBreakdownImpl extends _FeeStatusBreakdown {
  const _$FeeStatusBreakdownImpl({
    required this.paidCount,
    required this.pendingCount,
    required this.overdueCount,
  }) : super._();

  @override
  final int paidCount;
  @override
  final int pendingCount;
  @override
  final int overdueCount;

  @override
  String toString() {
    return 'FeeStatusBreakdown(paidCount: $paidCount, pendingCount: $pendingCount, overdueCount: $overdueCount)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$FeeStatusBreakdownImpl &&
            (identical(other.paidCount, paidCount) ||
                other.paidCount == paidCount) &&
            (identical(other.pendingCount, pendingCount) ||
                other.pendingCount == pendingCount) &&
            (identical(other.overdueCount, overdueCount) ||
                other.overdueCount == overdueCount));
  }

  @override
  int get hashCode =>
      Object.hash(runtimeType, paidCount, pendingCount, overdueCount);

  /// Create a copy of FeeStatusBreakdown
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$FeeStatusBreakdownImplCopyWith<_$FeeStatusBreakdownImpl> get copyWith =>
      __$$FeeStatusBreakdownImplCopyWithImpl<_$FeeStatusBreakdownImpl>(
        this,
        _$identity,
      );
}

abstract class _FeeStatusBreakdown extends FeeStatusBreakdown {
  const factory _FeeStatusBreakdown({
    required final int paidCount,
    required final int pendingCount,
    required final int overdueCount,
  }) = _$FeeStatusBreakdownImpl;
  const _FeeStatusBreakdown._() : super._();

  @override
  int get paidCount;
  @override
  int get pendingCount;
  @override
  int get overdueCount;

  /// Create a copy of FeeStatusBreakdown
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$FeeStatusBreakdownImplCopyWith<_$FeeStatusBreakdownImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
