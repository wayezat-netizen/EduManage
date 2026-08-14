// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'assessment_weightage.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

/// @nodoc
mixin _$AssessmentWeightage {
  double get quizzes => throw _privateConstructorUsedError;
  double get assignments => throw _privateConstructorUsedError;
  double get terms => throw _privateConstructorUsedError;
  DateTime get updatedAt => throw _privateConstructorUsedError;

  /// Create a copy of AssessmentWeightage
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $AssessmentWeightageCopyWith<AssessmentWeightage> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $AssessmentWeightageCopyWith<$Res> {
  factory $AssessmentWeightageCopyWith(
    AssessmentWeightage value,
    $Res Function(AssessmentWeightage) then,
  ) = _$AssessmentWeightageCopyWithImpl<$Res, AssessmentWeightage>;
  @useResult
  $Res call({
    double quizzes,
    double assignments,
    double terms,
    DateTime updatedAt,
  });
}

/// @nodoc
class _$AssessmentWeightageCopyWithImpl<$Res, $Val extends AssessmentWeightage>
    implements $AssessmentWeightageCopyWith<$Res> {
  _$AssessmentWeightageCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of AssessmentWeightage
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? quizzes = null,
    Object? assignments = null,
    Object? terms = null,
    Object? updatedAt = null,
  }) {
    return _then(
      _value.copyWith(
            quizzes: null == quizzes
                ? _value.quizzes
                : quizzes // ignore: cast_nullable_to_non_nullable
                      as double,
            assignments: null == assignments
                ? _value.assignments
                : assignments // ignore: cast_nullable_to_non_nullable
                      as double,
            terms: null == terms
                ? _value.terms
                : terms // ignore: cast_nullable_to_non_nullable
                      as double,
            updatedAt: null == updatedAt
                ? _value.updatedAt
                : updatedAt // ignore: cast_nullable_to_non_nullable
                      as DateTime,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$AssessmentWeightageImplCopyWith<$Res>
    implements $AssessmentWeightageCopyWith<$Res> {
  factory _$$AssessmentWeightageImplCopyWith(
    _$AssessmentWeightageImpl value,
    $Res Function(_$AssessmentWeightageImpl) then,
  ) = __$$AssessmentWeightageImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    double quizzes,
    double assignments,
    double terms,
    DateTime updatedAt,
  });
}

/// @nodoc
class __$$AssessmentWeightageImplCopyWithImpl<$Res>
    extends _$AssessmentWeightageCopyWithImpl<$Res, _$AssessmentWeightageImpl>
    implements _$$AssessmentWeightageImplCopyWith<$Res> {
  __$$AssessmentWeightageImplCopyWithImpl(
    _$AssessmentWeightageImpl _value,
    $Res Function(_$AssessmentWeightageImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of AssessmentWeightage
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? quizzes = null,
    Object? assignments = null,
    Object? terms = null,
    Object? updatedAt = null,
  }) {
    return _then(
      _$AssessmentWeightageImpl(
        quizzes: null == quizzes
            ? _value.quizzes
            : quizzes // ignore: cast_nullable_to_non_nullable
                  as double,
        assignments: null == assignments
            ? _value.assignments
            : assignments // ignore: cast_nullable_to_non_nullable
                  as double,
        terms: null == terms
            ? _value.terms
            : terms // ignore: cast_nullable_to_non_nullable
                  as double,
        updatedAt: null == updatedAt
            ? _value.updatedAt
            : updatedAt // ignore: cast_nullable_to_non_nullable
                  as DateTime,
      ),
    );
  }
}

/// @nodoc

class _$AssessmentWeightageImpl extends _AssessmentWeightage {
  const _$AssessmentWeightageImpl({
    required this.quizzes,
    required this.assignments,
    required this.terms,
    required this.updatedAt,
  }) : super._();

  @override
  final double quizzes;
  @override
  final double assignments;
  @override
  final double terms;
  @override
  final DateTime updatedAt;

  @override
  String toString() {
    return 'AssessmentWeightage(quizzes: $quizzes, assignments: $assignments, terms: $terms, updatedAt: $updatedAt)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$AssessmentWeightageImpl &&
            (identical(other.quizzes, quizzes) || other.quizzes == quizzes) &&
            (identical(other.assignments, assignments) ||
                other.assignments == assignments) &&
            (identical(other.terms, terms) || other.terms == terms) &&
            (identical(other.updatedAt, updatedAt) ||
                other.updatedAt == updatedAt));
  }

  @override
  int get hashCode =>
      Object.hash(runtimeType, quizzes, assignments, terms, updatedAt);

  /// Create a copy of AssessmentWeightage
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$AssessmentWeightageImplCopyWith<_$AssessmentWeightageImpl> get copyWith =>
      __$$AssessmentWeightageImplCopyWithImpl<_$AssessmentWeightageImpl>(
        this,
        _$identity,
      );
}

abstract class _AssessmentWeightage extends AssessmentWeightage {
  const factory _AssessmentWeightage({
    required final double quizzes,
    required final double assignments,
    required final double terms,
    required final DateTime updatedAt,
  }) = _$AssessmentWeightageImpl;
  const _AssessmentWeightage._() : super._();

  @override
  double get quizzes;
  @override
  double get assignments;
  @override
  double get terms;
  @override
  DateTime get updatedAt;

  /// Create a copy of AssessmentWeightage
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$AssessmentWeightageImplCopyWith<_$AssessmentWeightageImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
