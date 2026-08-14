// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'teacher_remark.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

TeacherRemark _$TeacherRemarkFromJson(Map<String, dynamic> json) {
  return _TeacherRemark.fromJson(json);
}

/// @nodoc
mixin _$TeacherRemark {
  String get id => throw _privateConstructorUsedError;
  String get studentId => throw _privateConstructorUsedError;
  String get studentName => throw _privateConstructorUsedError;
  String get classId => throw _privateConstructorUsedError;
  String get className => throw _privateConstructorUsedError;
  String get periodName =>
      throw _privateConstructorUsedError; // e.g. "August 2026", "Term 1", "Term 2"
  String get remarks => throw _privateConstructorUsedError;
  String get academicProgress =>
      throw _privateConstructorUsedError; // Excellent, Good, Average, Needs Improvement
  String? get conduct => throw _privateConstructorUsedError;
  String? get teacherName => throw _privateConstructorUsedError;
  DateTime? get updatedAt => throw _privateConstructorUsedError;

  /// Serializes this TeacherRemark to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of TeacherRemark
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $TeacherRemarkCopyWith<TeacherRemark> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $TeacherRemarkCopyWith<$Res> {
  factory $TeacherRemarkCopyWith(
    TeacherRemark value,
    $Res Function(TeacherRemark) then,
  ) = _$TeacherRemarkCopyWithImpl<$Res, TeacherRemark>;
  @useResult
  $Res call({
    String id,
    String studentId,
    String studentName,
    String classId,
    String className,
    String periodName,
    String remarks,
    String academicProgress,
    String? conduct,
    String? teacherName,
    DateTime? updatedAt,
  });
}

/// @nodoc
class _$TeacherRemarkCopyWithImpl<$Res, $Val extends TeacherRemark>
    implements $TeacherRemarkCopyWith<$Res> {
  _$TeacherRemarkCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of TeacherRemark
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? studentId = null,
    Object? studentName = null,
    Object? classId = null,
    Object? className = null,
    Object? periodName = null,
    Object? remarks = null,
    Object? academicProgress = null,
    Object? conduct = freezed,
    Object? teacherName = freezed,
    Object? updatedAt = freezed,
  }) {
    return _then(
      _value.copyWith(
            id: null == id
                ? _value.id
                : id // ignore: cast_nullable_to_non_nullable
                      as String,
            studentId: null == studentId
                ? _value.studentId
                : studentId // ignore: cast_nullable_to_non_nullable
                      as String,
            studentName: null == studentName
                ? _value.studentName
                : studentName // ignore: cast_nullable_to_non_nullable
                      as String,
            classId: null == classId
                ? _value.classId
                : classId // ignore: cast_nullable_to_non_nullable
                      as String,
            className: null == className
                ? _value.className
                : className // ignore: cast_nullable_to_non_nullable
                      as String,
            periodName: null == periodName
                ? _value.periodName
                : periodName // ignore: cast_nullable_to_non_nullable
                      as String,
            remarks: null == remarks
                ? _value.remarks
                : remarks // ignore: cast_nullable_to_non_nullable
                      as String,
            academicProgress: null == academicProgress
                ? _value.academicProgress
                : academicProgress // ignore: cast_nullable_to_non_nullable
                      as String,
            conduct: freezed == conduct
                ? _value.conduct
                : conduct // ignore: cast_nullable_to_non_nullable
                      as String?,
            teacherName: freezed == teacherName
                ? _value.teacherName
                : teacherName // ignore: cast_nullable_to_non_nullable
                      as String?,
            updatedAt: freezed == updatedAt
                ? _value.updatedAt
                : updatedAt // ignore: cast_nullable_to_non_nullable
                      as DateTime?,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$TeacherRemarkImplCopyWith<$Res>
    implements $TeacherRemarkCopyWith<$Res> {
  factory _$$TeacherRemarkImplCopyWith(
    _$TeacherRemarkImpl value,
    $Res Function(_$TeacherRemarkImpl) then,
  ) = __$$TeacherRemarkImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String id,
    String studentId,
    String studentName,
    String classId,
    String className,
    String periodName,
    String remarks,
    String academicProgress,
    String? conduct,
    String? teacherName,
    DateTime? updatedAt,
  });
}

/// @nodoc
class __$$TeacherRemarkImplCopyWithImpl<$Res>
    extends _$TeacherRemarkCopyWithImpl<$Res, _$TeacherRemarkImpl>
    implements _$$TeacherRemarkImplCopyWith<$Res> {
  __$$TeacherRemarkImplCopyWithImpl(
    _$TeacherRemarkImpl _value,
    $Res Function(_$TeacherRemarkImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of TeacherRemark
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? studentId = null,
    Object? studentName = null,
    Object? classId = null,
    Object? className = null,
    Object? periodName = null,
    Object? remarks = null,
    Object? academicProgress = null,
    Object? conduct = freezed,
    Object? teacherName = freezed,
    Object? updatedAt = freezed,
  }) {
    return _then(
      _$TeacherRemarkImpl(
        id: null == id
            ? _value.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String,
        studentId: null == studentId
            ? _value.studentId
            : studentId // ignore: cast_nullable_to_non_nullable
                  as String,
        studentName: null == studentName
            ? _value.studentName
            : studentName // ignore: cast_nullable_to_non_nullable
                  as String,
        classId: null == classId
            ? _value.classId
            : classId // ignore: cast_nullable_to_non_nullable
                  as String,
        className: null == className
            ? _value.className
            : className // ignore: cast_nullable_to_non_nullable
                  as String,
        periodName: null == periodName
            ? _value.periodName
            : periodName // ignore: cast_nullable_to_non_nullable
                  as String,
        remarks: null == remarks
            ? _value.remarks
            : remarks // ignore: cast_nullable_to_non_nullable
                  as String,
        academicProgress: null == academicProgress
            ? _value.academicProgress
            : academicProgress // ignore: cast_nullable_to_non_nullable
                  as String,
        conduct: freezed == conduct
            ? _value.conduct
            : conduct // ignore: cast_nullable_to_non_nullable
                  as String?,
        teacherName: freezed == teacherName
            ? _value.teacherName
            : teacherName // ignore: cast_nullable_to_non_nullable
                  as String?,
        updatedAt: freezed == updatedAt
            ? _value.updatedAt
            : updatedAt // ignore: cast_nullable_to_non_nullable
                  as DateTime?,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$TeacherRemarkImpl implements _TeacherRemark {
  const _$TeacherRemarkImpl({
    required this.id,
    required this.studentId,
    required this.studentName,
    required this.classId,
    required this.className,
    required this.periodName,
    required this.remarks,
    this.academicProgress = 'Good',
    this.conduct,
    this.teacherName,
    this.updatedAt,
  });

  factory _$TeacherRemarkImpl.fromJson(Map<String, dynamic> json) =>
      _$$TeacherRemarkImplFromJson(json);

  @override
  final String id;
  @override
  final String studentId;
  @override
  final String studentName;
  @override
  final String classId;
  @override
  final String className;
  @override
  final String periodName;
  // e.g. "August 2026", "Term 1", "Term 2"
  @override
  final String remarks;
  @override
  @JsonKey()
  final String academicProgress;
  // Excellent, Good, Average, Needs Improvement
  @override
  final String? conduct;
  @override
  final String? teacherName;
  @override
  final DateTime? updatedAt;

  @override
  String toString() {
    return 'TeacherRemark(id: $id, studentId: $studentId, studentName: $studentName, classId: $classId, className: $className, periodName: $periodName, remarks: $remarks, academicProgress: $academicProgress, conduct: $conduct, teacherName: $teacherName, updatedAt: $updatedAt)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$TeacherRemarkImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.studentId, studentId) ||
                other.studentId == studentId) &&
            (identical(other.studentName, studentName) ||
                other.studentName == studentName) &&
            (identical(other.classId, classId) || other.classId == classId) &&
            (identical(other.className, className) ||
                other.className == className) &&
            (identical(other.periodName, periodName) ||
                other.periodName == periodName) &&
            (identical(other.remarks, remarks) || other.remarks == remarks) &&
            (identical(other.academicProgress, academicProgress) ||
                other.academicProgress == academicProgress) &&
            (identical(other.conduct, conduct) || other.conduct == conduct) &&
            (identical(other.teacherName, teacherName) ||
                other.teacherName == teacherName) &&
            (identical(other.updatedAt, updatedAt) ||
                other.updatedAt == updatedAt));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
    runtimeType,
    id,
    studentId,
    studentName,
    classId,
    className,
    periodName,
    remarks,
    academicProgress,
    conduct,
    teacherName,
    updatedAt,
  );

  /// Create a copy of TeacherRemark
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$TeacherRemarkImplCopyWith<_$TeacherRemarkImpl> get copyWith =>
      __$$TeacherRemarkImplCopyWithImpl<_$TeacherRemarkImpl>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$TeacherRemarkImplToJson(this);
  }
}

abstract class _TeacherRemark implements TeacherRemark {
  const factory _TeacherRemark({
    required final String id,
    required final String studentId,
    required final String studentName,
    required final String classId,
    required final String className,
    required final String periodName,
    required final String remarks,
    final String academicProgress,
    final String? conduct,
    final String? teacherName,
    final DateTime? updatedAt,
  }) = _$TeacherRemarkImpl;

  factory _TeacherRemark.fromJson(Map<String, dynamic> json) =
      _$TeacherRemarkImpl.fromJson;

  @override
  String get id;
  @override
  String get studentId;
  @override
  String get studentName;
  @override
  String get classId;
  @override
  String get className;
  @override
  String get periodName; // e.g. "August 2026", "Term 1", "Term 2"
  @override
  String get remarks;
  @override
  String get academicProgress; // Excellent, Good, Average, Needs Improvement
  @override
  String? get conduct;
  @override
  String? get teacherName;
  @override
  DateTime? get updatedAt;

  /// Create a copy of TeacherRemark
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$TeacherRemarkImplCopyWith<_$TeacherRemarkImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
