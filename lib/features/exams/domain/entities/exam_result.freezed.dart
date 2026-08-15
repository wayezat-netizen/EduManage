// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'exam_result.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

/// @nodoc
mixin _$SubjectScore {
  String get subjectName => throw _privateConstructorUsedError;
  double get maxMarks => throw _privateConstructorUsedError;

  /// Null until the mark is entered.
  double? get obtained => throw _privateConstructorUsedError;
  String get curriculumType => throw _privateConstructorUsedError;

  /// Create a copy of SubjectScore
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $SubjectScoreCopyWith<SubjectScore> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $SubjectScoreCopyWith<$Res> {
  factory $SubjectScoreCopyWith(
    SubjectScore value,
    $Res Function(SubjectScore) then,
  ) = _$SubjectScoreCopyWithImpl<$Res, SubjectScore>;
  @useResult
  $Res call({
    String subjectName,
    double maxMarks,
    double? obtained,
    String curriculumType,
  });
}

/// @nodoc
class _$SubjectScoreCopyWithImpl<$Res, $Val extends SubjectScore>
    implements $SubjectScoreCopyWith<$Res> {
  _$SubjectScoreCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of SubjectScore
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? subjectName = null,
    Object? maxMarks = null,
    Object? obtained = freezed,
    Object? curriculumType = null,
  }) {
    return _then(
      _value.copyWith(
            subjectName: null == subjectName
                ? _value.subjectName
                : subjectName // ignore: cast_nullable_to_non_nullable
                      as String,
            maxMarks: null == maxMarks
                ? _value.maxMarks
                : maxMarks // ignore: cast_nullable_to_non_nullable
                      as double,
            obtained: freezed == obtained
                ? _value.obtained
                : obtained // ignore: cast_nullable_to_non_nullable
                      as double?,
            curriculumType: null == curriculumType
                ? _value.curriculumType
                : curriculumType // ignore: cast_nullable_to_non_nullable
                      as String,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$SubjectScoreImplCopyWith<$Res>
    implements $SubjectScoreCopyWith<$Res> {
  factory _$$SubjectScoreImplCopyWith(
    _$SubjectScoreImpl value,
    $Res Function(_$SubjectScoreImpl) then,
  ) = __$$SubjectScoreImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String subjectName,
    double maxMarks,
    double? obtained,
    String curriculumType,
  });
}

/// @nodoc
class __$$SubjectScoreImplCopyWithImpl<$Res>
    extends _$SubjectScoreCopyWithImpl<$Res, _$SubjectScoreImpl>
    implements _$$SubjectScoreImplCopyWith<$Res> {
  __$$SubjectScoreImplCopyWithImpl(
    _$SubjectScoreImpl _value,
    $Res Function(_$SubjectScoreImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of SubjectScore
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? subjectName = null,
    Object? maxMarks = null,
    Object? obtained = freezed,
    Object? curriculumType = null,
  }) {
    return _then(
      _$SubjectScoreImpl(
        subjectName: null == subjectName
            ? _value.subjectName
            : subjectName // ignore: cast_nullable_to_non_nullable
                  as String,
        maxMarks: null == maxMarks
            ? _value.maxMarks
            : maxMarks // ignore: cast_nullable_to_non_nullable
                  as double,
        obtained: freezed == obtained
            ? _value.obtained
            : obtained // ignore: cast_nullable_to_non_nullable
                  as double?,
        curriculumType: null == curriculumType
            ? _value.curriculumType
            : curriculumType // ignore: cast_nullable_to_non_nullable
                  as String,
      ),
    );
  }
}

/// @nodoc

class _$SubjectScoreImpl extends _SubjectScore {
  const _$SubjectScoreImpl({
    required this.subjectName,
    required this.maxMarks,
    this.obtained,
    this.curriculumType = CurriculumType.middle,
  }) : super._();

  @override
  final String subjectName;
  @override
  final double maxMarks;

  /// Null until the mark is entered.
  @override
  final double? obtained;
  @override
  @JsonKey()
  final String curriculumType;

  @override
  String toString() {
    return 'SubjectScore(subjectName: $subjectName, maxMarks: $maxMarks, obtained: $obtained, curriculumType: $curriculumType)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$SubjectScoreImpl &&
            (identical(other.subjectName, subjectName) ||
                other.subjectName == subjectName) &&
            (identical(other.maxMarks, maxMarks) ||
                other.maxMarks == maxMarks) &&
            (identical(other.obtained, obtained) ||
                other.obtained == obtained) &&
            (identical(other.curriculumType, curriculumType) ||
                other.curriculumType == curriculumType));
  }

  @override
  int get hashCode =>
      Object.hash(runtimeType, subjectName, maxMarks, obtained, curriculumType);

  /// Create a copy of SubjectScore
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$SubjectScoreImplCopyWith<_$SubjectScoreImpl> get copyWith =>
      __$$SubjectScoreImplCopyWithImpl<_$SubjectScoreImpl>(this, _$identity);
}

abstract class _SubjectScore extends SubjectScore {
  const factory _SubjectScore({
    required final String subjectName,
    required final double maxMarks,
    final double? obtained,
    final String curriculumType,
  }) = _$SubjectScoreImpl;
  const _SubjectScore._() : super._();

  @override
  String get subjectName;
  @override
  double get maxMarks;

  /// Null until the mark is entered.
  @override
  double? get obtained;
  @override
  String get curriculumType;

  /// Create a copy of SubjectScore
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$SubjectScoreImplCopyWith<_$SubjectScoreImpl> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
mixin _$StudentExamResult {
  String get studentId => throw _privateConstructorUsedError;
  String get studentName => throw _privateConstructorUsedError;
  List<SubjectScore> get scores => throw _privateConstructorUsedError;
  String get curriculumType => throw _privateConstructorUsedError;

  /// Create a copy of StudentExamResult
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $StudentExamResultCopyWith<StudentExamResult> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $StudentExamResultCopyWith<$Res> {
  factory $StudentExamResultCopyWith(
    StudentExamResult value,
    $Res Function(StudentExamResult) then,
  ) = _$StudentExamResultCopyWithImpl<$Res, StudentExamResult>;
  @useResult
  $Res call({
    String studentId,
    String studentName,
    List<SubjectScore> scores,
    String curriculumType,
  });
}

/// @nodoc
class _$StudentExamResultCopyWithImpl<$Res, $Val extends StudentExamResult>
    implements $StudentExamResultCopyWith<$Res> {
  _$StudentExamResultCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of StudentExamResult
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? studentId = null,
    Object? studentName = null,
    Object? scores = null,
    Object? curriculumType = null,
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
            scores: null == scores
                ? _value.scores
                : scores // ignore: cast_nullable_to_non_nullable
                      as List<SubjectScore>,
            curriculumType: null == curriculumType
                ? _value.curriculumType
                : curriculumType // ignore: cast_nullable_to_non_nullable
                      as String,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$StudentExamResultImplCopyWith<$Res>
    implements $StudentExamResultCopyWith<$Res> {
  factory _$$StudentExamResultImplCopyWith(
    _$StudentExamResultImpl value,
    $Res Function(_$StudentExamResultImpl) then,
  ) = __$$StudentExamResultImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String studentId,
    String studentName,
    List<SubjectScore> scores,
    String curriculumType,
  });
}

/// @nodoc
class __$$StudentExamResultImplCopyWithImpl<$Res>
    extends _$StudentExamResultCopyWithImpl<$Res, _$StudentExamResultImpl>
    implements _$$StudentExamResultImplCopyWith<$Res> {
  __$$StudentExamResultImplCopyWithImpl(
    _$StudentExamResultImpl _value,
    $Res Function(_$StudentExamResultImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of StudentExamResult
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? studentId = null,
    Object? studentName = null,
    Object? scores = null,
    Object? curriculumType = null,
  }) {
    return _then(
      _$StudentExamResultImpl(
        studentId: null == studentId
            ? _value.studentId
            : studentId // ignore: cast_nullable_to_non_nullable
                  as String,
        studentName: null == studentName
            ? _value.studentName
            : studentName // ignore: cast_nullable_to_non_nullable
                  as String,
        scores: null == scores
            ? _value._scores
            : scores // ignore: cast_nullable_to_non_nullable
                  as List<SubjectScore>,
        curriculumType: null == curriculumType
            ? _value.curriculumType
            : curriculumType // ignore: cast_nullable_to_non_nullable
                  as String,
      ),
    );
  }
}

/// @nodoc

class _$StudentExamResultImpl extends _StudentExamResult {
  const _$StudentExamResultImpl({
    required this.studentId,
    required this.studentName,
    required final List<SubjectScore> scores,
    this.curriculumType = CurriculumType.middle,
  }) : _scores = scores,
       super._();

  @override
  final String studentId;
  @override
  final String studentName;
  final List<SubjectScore> _scores;
  @override
  List<SubjectScore> get scores {
    if (_scores is EqualUnmodifiableListView) return _scores;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_scores);
  }

  @override
  @JsonKey()
  final String curriculumType;

  @override
  String toString() {
    return 'StudentExamResult(studentId: $studentId, studentName: $studentName, scores: $scores, curriculumType: $curriculumType)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$StudentExamResultImpl &&
            (identical(other.studentId, studentId) ||
                other.studentId == studentId) &&
            (identical(other.studentName, studentName) ||
                other.studentName == studentName) &&
            const DeepCollectionEquality().equals(other._scores, _scores) &&
            (identical(other.curriculumType, curriculumType) ||
                other.curriculumType == curriculumType));
  }

  @override
  int get hashCode => Object.hash(
    runtimeType,
    studentId,
    studentName,
    const DeepCollectionEquality().hash(_scores),
    curriculumType,
  );

  /// Create a copy of StudentExamResult
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$StudentExamResultImplCopyWith<_$StudentExamResultImpl> get copyWith =>
      __$$StudentExamResultImplCopyWithImpl<_$StudentExamResultImpl>(
        this,
        _$identity,
      );
}

abstract class _StudentExamResult extends StudentExamResult {
  const factory _StudentExamResult({
    required final String studentId,
    required final String studentName,
    required final List<SubjectScore> scores,
    final String curriculumType,
  }) = _$StudentExamResultImpl;
  const _StudentExamResult._() : super._();

  @override
  String get studentId;
  @override
  String get studentName;
  @override
  List<SubjectScore> get scores;
  @override
  String get curriculumType;

  /// Create a copy of StudentExamResult
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$StudentExamResultImplCopyWith<_$StudentExamResultImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
