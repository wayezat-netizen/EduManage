// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'finance_report.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

/// @nodoc
mixin _$NamedSummary {
  String get label => throw _privateConstructorUsedError;
  String? get sublabel => throw _privateConstructorUsedError;
  FinanceSummary get summary => throw _privateConstructorUsedError;

  /// Create a copy of NamedSummary
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $NamedSummaryCopyWith<NamedSummary> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $NamedSummaryCopyWith<$Res> {
  factory $NamedSummaryCopyWith(
    NamedSummary value,
    $Res Function(NamedSummary) then,
  ) = _$NamedSummaryCopyWithImpl<$Res, NamedSummary>;
  @useResult
  $Res call({String label, String? sublabel, FinanceSummary summary});

  $FinanceSummaryCopyWith<$Res> get summary;
}

/// @nodoc
class _$NamedSummaryCopyWithImpl<$Res, $Val extends NamedSummary>
    implements $NamedSummaryCopyWith<$Res> {
  _$NamedSummaryCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of NamedSummary
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? label = null,
    Object? sublabel = freezed,
    Object? summary = null,
  }) {
    return _then(
      _value.copyWith(
            label: null == label
                ? _value.label
                : label // ignore: cast_nullable_to_non_nullable
                      as String,
            sublabel: freezed == sublabel
                ? _value.sublabel
                : sublabel // ignore: cast_nullable_to_non_nullable
                      as String?,
            summary: null == summary
                ? _value.summary
                : summary // ignore: cast_nullable_to_non_nullable
                      as FinanceSummary,
          )
          as $Val,
    );
  }

  /// Create a copy of NamedSummary
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $FinanceSummaryCopyWith<$Res> get summary {
    return $FinanceSummaryCopyWith<$Res>(_value.summary, (value) {
      return _then(_value.copyWith(summary: value) as $Val);
    });
  }
}

/// @nodoc
abstract class _$$NamedSummaryImplCopyWith<$Res>
    implements $NamedSummaryCopyWith<$Res> {
  factory _$$NamedSummaryImplCopyWith(
    _$NamedSummaryImpl value,
    $Res Function(_$NamedSummaryImpl) then,
  ) = __$$NamedSummaryImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({String label, String? sublabel, FinanceSummary summary});

  @override
  $FinanceSummaryCopyWith<$Res> get summary;
}

/// @nodoc
class __$$NamedSummaryImplCopyWithImpl<$Res>
    extends _$NamedSummaryCopyWithImpl<$Res, _$NamedSummaryImpl>
    implements _$$NamedSummaryImplCopyWith<$Res> {
  __$$NamedSummaryImplCopyWithImpl(
    _$NamedSummaryImpl _value,
    $Res Function(_$NamedSummaryImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of NamedSummary
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? label = null,
    Object? sublabel = freezed,
    Object? summary = null,
  }) {
    return _then(
      _$NamedSummaryImpl(
        label: null == label
            ? _value.label
            : label // ignore: cast_nullable_to_non_nullable
                  as String,
        sublabel: freezed == sublabel
            ? _value.sublabel
            : sublabel // ignore: cast_nullable_to_non_nullable
                  as String?,
        summary: null == summary
            ? _value.summary
            : summary // ignore: cast_nullable_to_non_nullable
                  as FinanceSummary,
      ),
    );
  }
}

/// @nodoc

class _$NamedSummaryImpl implements _NamedSummary {
  const _$NamedSummaryImpl({
    required this.label,
    this.sublabel,
    required this.summary,
  });

  @override
  final String label;
  @override
  final String? sublabel;
  @override
  final FinanceSummary summary;

  @override
  String toString() {
    return 'NamedSummary(label: $label, sublabel: $sublabel, summary: $summary)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$NamedSummaryImpl &&
            (identical(other.label, label) || other.label == label) &&
            (identical(other.sublabel, sublabel) ||
                other.sublabel == sublabel) &&
            (identical(other.summary, summary) || other.summary == summary));
  }

  @override
  int get hashCode => Object.hash(runtimeType, label, sublabel, summary);

  /// Create a copy of NamedSummary
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$NamedSummaryImplCopyWith<_$NamedSummaryImpl> get copyWith =>
      __$$NamedSummaryImplCopyWithImpl<_$NamedSummaryImpl>(this, _$identity);
}

abstract class _NamedSummary implements NamedSummary {
  const factory _NamedSummary({
    required final String label,
    final String? sublabel,
    required final FinanceSummary summary,
  }) = _$NamedSummaryImpl;

  @override
  String get label;
  @override
  String? get sublabel;
  @override
  FinanceSummary get summary;

  /// Create a copy of NamedSummary
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$NamedSummaryImplCopyWith<_$NamedSummaryImpl> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
mixin _$YearlySummary {
  String get year => throw _privateConstructorUsedError;
  double get expected => throw _privateConstructorUsedError;
  double get collected => throw _privateConstructorUsedError;

  /// Create a copy of YearlySummary
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $YearlySummaryCopyWith<YearlySummary> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $YearlySummaryCopyWith<$Res> {
  factory $YearlySummaryCopyWith(
    YearlySummary value,
    $Res Function(YearlySummary) then,
  ) = _$YearlySummaryCopyWithImpl<$Res, YearlySummary>;
  @useResult
  $Res call({String year, double expected, double collected});
}

/// @nodoc
class _$YearlySummaryCopyWithImpl<$Res, $Val extends YearlySummary>
    implements $YearlySummaryCopyWith<$Res> {
  _$YearlySummaryCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of YearlySummary
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? year = null,
    Object? expected = null,
    Object? collected = null,
  }) {
    return _then(
      _value.copyWith(
            year: null == year
                ? _value.year
                : year // ignore: cast_nullable_to_non_nullable
                      as String,
            expected: null == expected
                ? _value.expected
                : expected // ignore: cast_nullable_to_non_nullable
                      as double,
            collected: null == collected
                ? _value.collected
                : collected // ignore: cast_nullable_to_non_nullable
                      as double,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$YearlySummaryImplCopyWith<$Res>
    implements $YearlySummaryCopyWith<$Res> {
  factory _$$YearlySummaryImplCopyWith(
    _$YearlySummaryImpl value,
    $Res Function(_$YearlySummaryImpl) then,
  ) = __$$YearlySummaryImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({String year, double expected, double collected});
}

/// @nodoc
class __$$YearlySummaryImplCopyWithImpl<$Res>
    extends _$YearlySummaryCopyWithImpl<$Res, _$YearlySummaryImpl>
    implements _$$YearlySummaryImplCopyWith<$Res> {
  __$$YearlySummaryImplCopyWithImpl(
    _$YearlySummaryImpl _value,
    $Res Function(_$YearlySummaryImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of YearlySummary
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? year = null,
    Object? expected = null,
    Object? collected = null,
  }) {
    return _then(
      _$YearlySummaryImpl(
        year: null == year
            ? _value.year
            : year // ignore: cast_nullable_to_non_nullable
                  as String,
        expected: null == expected
            ? _value.expected
            : expected // ignore: cast_nullable_to_non_nullable
                  as double,
        collected: null == collected
            ? _value.collected
            : collected // ignore: cast_nullable_to_non_nullable
                  as double,
      ),
    );
  }
}

/// @nodoc

class _$YearlySummaryImpl extends _YearlySummary {
  const _$YearlySummaryImpl({
    required this.year,
    required this.expected,
    required this.collected,
  }) : super._();

  @override
  final String year;
  @override
  final double expected;
  @override
  final double collected;

  @override
  String toString() {
    return 'YearlySummary(year: $year, expected: $expected, collected: $collected)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$YearlySummaryImpl &&
            (identical(other.year, year) || other.year == year) &&
            (identical(other.expected, expected) ||
                other.expected == expected) &&
            (identical(other.collected, collected) ||
                other.collected == collected));
  }

  @override
  int get hashCode => Object.hash(runtimeType, year, expected, collected);

  /// Create a copy of YearlySummary
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$YearlySummaryImplCopyWith<_$YearlySummaryImpl> get copyWith =>
      __$$YearlySummaryImplCopyWithImpl<_$YearlySummaryImpl>(this, _$identity);
}

abstract class _YearlySummary extends YearlySummary {
  const factory _YearlySummary({
    required final String year,
    required final double expected,
    required final double collected,
  }) = _$YearlySummaryImpl;
  const _YearlySummary._() : super._();

  @override
  String get year;
  @override
  double get expected;
  @override
  double get collected;

  /// Create a copy of YearlySummary
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$YearlySummaryImplCopyWith<_$YearlySummaryImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
