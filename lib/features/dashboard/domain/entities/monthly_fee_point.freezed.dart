// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'monthly_fee_point.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

/// @nodoc
mixin _$MonthlyFeePoint {
  String get label => throw _privateConstructorUsedError;
  double get collectedAmount => throw _privateConstructorUsedError;
  double get billedAmount => throw _privateConstructorUsedError;

  /// Create a copy of MonthlyFeePoint
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $MonthlyFeePointCopyWith<MonthlyFeePoint> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $MonthlyFeePointCopyWith<$Res> {
  factory $MonthlyFeePointCopyWith(
    MonthlyFeePoint value,
    $Res Function(MonthlyFeePoint) then,
  ) = _$MonthlyFeePointCopyWithImpl<$Res, MonthlyFeePoint>;
  @useResult
  $Res call({String label, double collectedAmount, double billedAmount});
}

/// @nodoc
class _$MonthlyFeePointCopyWithImpl<$Res, $Val extends MonthlyFeePoint>
    implements $MonthlyFeePointCopyWith<$Res> {
  _$MonthlyFeePointCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of MonthlyFeePoint
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? label = null,
    Object? collectedAmount = null,
    Object? billedAmount = null,
  }) {
    return _then(
      _value.copyWith(
            label: null == label
                ? _value.label
                : label // ignore: cast_nullable_to_non_nullable
                      as String,
            collectedAmount: null == collectedAmount
                ? _value.collectedAmount
                : collectedAmount // ignore: cast_nullable_to_non_nullable
                      as double,
            billedAmount: null == billedAmount
                ? _value.billedAmount
                : billedAmount // ignore: cast_nullable_to_non_nullable
                      as double,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$MonthlyFeePointImplCopyWith<$Res>
    implements $MonthlyFeePointCopyWith<$Res> {
  factory _$$MonthlyFeePointImplCopyWith(
    _$MonthlyFeePointImpl value,
    $Res Function(_$MonthlyFeePointImpl) then,
  ) = __$$MonthlyFeePointImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({String label, double collectedAmount, double billedAmount});
}

/// @nodoc
class __$$MonthlyFeePointImplCopyWithImpl<$Res>
    extends _$MonthlyFeePointCopyWithImpl<$Res, _$MonthlyFeePointImpl>
    implements _$$MonthlyFeePointImplCopyWith<$Res> {
  __$$MonthlyFeePointImplCopyWithImpl(
    _$MonthlyFeePointImpl _value,
    $Res Function(_$MonthlyFeePointImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of MonthlyFeePoint
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? label = null,
    Object? collectedAmount = null,
    Object? billedAmount = null,
  }) {
    return _then(
      _$MonthlyFeePointImpl(
        label: null == label
            ? _value.label
            : label // ignore: cast_nullable_to_non_nullable
                  as String,
        collectedAmount: null == collectedAmount
            ? _value.collectedAmount
            : collectedAmount // ignore: cast_nullable_to_non_nullable
                  as double,
        billedAmount: null == billedAmount
            ? _value.billedAmount
            : billedAmount // ignore: cast_nullable_to_non_nullable
                  as double,
      ),
    );
  }
}

/// @nodoc

class _$MonthlyFeePointImpl implements _MonthlyFeePoint {
  const _$MonthlyFeePointImpl({
    required this.label,
    required this.collectedAmount,
    required this.billedAmount,
  });

  @override
  final String label;
  @override
  final double collectedAmount;
  @override
  final double billedAmount;

  @override
  String toString() {
    return 'MonthlyFeePoint(label: $label, collectedAmount: $collectedAmount, billedAmount: $billedAmount)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$MonthlyFeePointImpl &&
            (identical(other.label, label) || other.label == label) &&
            (identical(other.collectedAmount, collectedAmount) ||
                other.collectedAmount == collectedAmount) &&
            (identical(other.billedAmount, billedAmount) ||
                other.billedAmount == billedAmount));
  }

  @override
  int get hashCode =>
      Object.hash(runtimeType, label, collectedAmount, billedAmount);

  /// Create a copy of MonthlyFeePoint
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$MonthlyFeePointImplCopyWith<_$MonthlyFeePointImpl> get copyWith =>
      __$$MonthlyFeePointImplCopyWithImpl<_$MonthlyFeePointImpl>(
        this,
        _$identity,
      );
}

abstract class _MonthlyFeePoint implements MonthlyFeePoint {
  const factory _MonthlyFeePoint({
    required final String label,
    required final double collectedAmount,
    required final double billedAmount,
  }) = _$MonthlyFeePointImpl;

  @override
  String get label;
  @override
  double get collectedAmount;
  @override
  double get billedAmount;

  /// Create a copy of MonthlyFeePoint
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$MonthlyFeePointImplCopyWith<_$MonthlyFeePointImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
