// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'mark.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

/// @nodoc
mixin _$Mark {
  String get examId => throw _privateConstructorUsedError;
  String get studentId => throw _privateConstructorUsedError;
  String get studentName => throw _privateConstructorUsedError;
  String get subjectId => throw _privateConstructorUsedError;
  double? get marksObtained => throw _privateConstructorUsedError;

  /// Create a copy of Mark
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $MarkCopyWith<Mark> get copyWith => throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $MarkCopyWith<$Res> {
  factory $MarkCopyWith(Mark value, $Res Function(Mark) then) =
      _$MarkCopyWithImpl<$Res, Mark>;
  @useResult
  $Res call({
    String examId,
    String studentId,
    String studentName,
    String subjectId,
    double? marksObtained,
  });
}

/// @nodoc
class _$MarkCopyWithImpl<$Res, $Val extends Mark>
    implements $MarkCopyWith<$Res> {
  _$MarkCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of Mark
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? examId = null,
    Object? studentId = null,
    Object? studentName = null,
    Object? subjectId = null,
    Object? marksObtained = freezed,
  }) {
    return _then(
      _value.copyWith(
            examId: null == examId
                ? _value.examId
                : examId // ignore: cast_nullable_to_non_nullable
                      as String,
            studentId: null == studentId
                ? _value.studentId
                : studentId // ignore: cast_nullable_to_non_nullable
                      as String,
            studentName: null == studentName
                ? _value.studentName
                : studentName // ignore: cast_nullable_to_non_nullable
                      as String,
            subjectId: null == subjectId
                ? _value.subjectId
                : subjectId // ignore: cast_nullable_to_non_nullable
                      as String,
            marksObtained: freezed == marksObtained
                ? _value.marksObtained
                : marksObtained // ignore: cast_nullable_to_non_nullable
                      as double?,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$MarkImplCopyWith<$Res> implements $MarkCopyWith<$Res> {
  factory _$$MarkImplCopyWith(
    _$MarkImpl value,
    $Res Function(_$MarkImpl) then,
  ) = __$$MarkImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String examId,
    String studentId,
    String studentName,
    String subjectId,
    double? marksObtained,
  });
}

/// @nodoc
class __$$MarkImplCopyWithImpl<$Res>
    extends _$MarkCopyWithImpl<$Res, _$MarkImpl>
    implements _$$MarkImplCopyWith<$Res> {
  __$$MarkImplCopyWithImpl(_$MarkImpl _value, $Res Function(_$MarkImpl) _then)
    : super(_value, _then);

  /// Create a copy of Mark
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? examId = null,
    Object? studentId = null,
    Object? studentName = null,
    Object? subjectId = null,
    Object? marksObtained = freezed,
  }) {
    return _then(
      _$MarkImpl(
        examId: null == examId
            ? _value.examId
            : examId // ignore: cast_nullable_to_non_nullable
                  as String,
        studentId: null == studentId
            ? _value.studentId
            : studentId // ignore: cast_nullable_to_non_nullable
                  as String,
        studentName: null == studentName
            ? _value.studentName
            : studentName // ignore: cast_nullable_to_non_nullable
                  as String,
        subjectId: null == subjectId
            ? _value.subjectId
            : subjectId // ignore: cast_nullable_to_non_nullable
                  as String,
        marksObtained: freezed == marksObtained
            ? _value.marksObtained
            : marksObtained // ignore: cast_nullable_to_non_nullable
                  as double?,
      ),
    );
  }
}

/// @nodoc

class _$MarkImpl implements _Mark {
  const _$MarkImpl({
    required this.examId,
    required this.studentId,
    required this.studentName,
    required this.subjectId,
    this.marksObtained,
  });

  @override
  final String examId;
  @override
  final String studentId;
  @override
  final String studentName;
  @override
  final String subjectId;
  @override
  final double? marksObtained;

  @override
  String toString() {
    return 'Mark(examId: $examId, studentId: $studentId, studentName: $studentName, subjectId: $subjectId, marksObtained: $marksObtained)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$MarkImpl &&
            (identical(other.examId, examId) || other.examId == examId) &&
            (identical(other.studentId, studentId) ||
                other.studentId == studentId) &&
            (identical(other.studentName, studentName) ||
                other.studentName == studentName) &&
            (identical(other.subjectId, subjectId) ||
                other.subjectId == subjectId) &&
            (identical(other.marksObtained, marksObtained) ||
                other.marksObtained == marksObtained));
  }

  @override
  int get hashCode => Object.hash(
    runtimeType,
    examId,
    studentId,
    studentName,
    subjectId,
    marksObtained,
  );

  /// Create a copy of Mark
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$MarkImplCopyWith<_$MarkImpl> get copyWith =>
      __$$MarkImplCopyWithImpl<_$MarkImpl>(this, _$identity);
}

abstract class _Mark implements Mark {
  const factory _Mark({
    required final String examId,
    required final String studentId,
    required final String studentName,
    required final String subjectId,
    final double? marksObtained,
  }) = _$MarkImpl;

  @override
  String get examId;
  @override
  String get studentId;
  @override
  String get studentName;
  @override
  String get subjectId;
  @override
  double? get marksObtained;

  /// Create a copy of Mark
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$MarkImplCopyWith<_$MarkImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
