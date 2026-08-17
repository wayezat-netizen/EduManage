// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'exam.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

/// @nodoc
mixin _$ExamSubject {
  String get subjectId => throw _privateConstructorUsedError;
  String get subjectName => throw _privateConstructorUsedError;
  double get maxMarks => throw _privateConstructorUsedError;

  /// Create a copy of ExamSubject
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $ExamSubjectCopyWith<ExamSubject> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $ExamSubjectCopyWith<$Res> {
  factory $ExamSubjectCopyWith(
    ExamSubject value,
    $Res Function(ExamSubject) then,
  ) = _$ExamSubjectCopyWithImpl<$Res, ExamSubject>;
  @useResult
  $Res call({String subjectId, String subjectName, double maxMarks});
}

/// @nodoc
class _$ExamSubjectCopyWithImpl<$Res, $Val extends ExamSubject>
    implements $ExamSubjectCopyWith<$Res> {
  _$ExamSubjectCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of ExamSubject
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? subjectId = null,
    Object? subjectName = null,
    Object? maxMarks = null,
  }) {
    return _then(
      _value.copyWith(
            subjectId: null == subjectId
                ? _value.subjectId
                : subjectId // ignore: cast_nullable_to_non_nullable
                      as String,
            subjectName: null == subjectName
                ? _value.subjectName
                : subjectName // ignore: cast_nullable_to_non_nullable
                      as String,
            maxMarks: null == maxMarks
                ? _value.maxMarks
                : maxMarks // ignore: cast_nullable_to_non_nullable
                      as double,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$ExamSubjectImplCopyWith<$Res>
    implements $ExamSubjectCopyWith<$Res> {
  factory _$$ExamSubjectImplCopyWith(
    _$ExamSubjectImpl value,
    $Res Function(_$ExamSubjectImpl) then,
  ) = __$$ExamSubjectImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({String subjectId, String subjectName, double maxMarks});
}

/// @nodoc
class __$$ExamSubjectImplCopyWithImpl<$Res>
    extends _$ExamSubjectCopyWithImpl<$Res, _$ExamSubjectImpl>
    implements _$$ExamSubjectImplCopyWith<$Res> {
  __$$ExamSubjectImplCopyWithImpl(
    _$ExamSubjectImpl _value,
    $Res Function(_$ExamSubjectImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of ExamSubject
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? subjectId = null,
    Object? subjectName = null,
    Object? maxMarks = null,
  }) {
    return _then(
      _$ExamSubjectImpl(
        subjectId: null == subjectId
            ? _value.subjectId
            : subjectId // ignore: cast_nullable_to_non_nullable
                  as String,
        subjectName: null == subjectName
            ? _value.subjectName
            : subjectName // ignore: cast_nullable_to_non_nullable
                  as String,
        maxMarks: null == maxMarks
            ? _value.maxMarks
            : maxMarks // ignore: cast_nullable_to_non_nullable
                  as double,
      ),
    );
  }
}

/// @nodoc

class _$ExamSubjectImpl implements _ExamSubject {
  const _$ExamSubjectImpl({
    required this.subjectId,
    required this.subjectName,
    required this.maxMarks,
  });

  @override
  final String subjectId;
  @override
  final String subjectName;
  @override
  final double maxMarks;

  @override
  String toString() {
    return 'ExamSubject(subjectId: $subjectId, subjectName: $subjectName, maxMarks: $maxMarks)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$ExamSubjectImpl &&
            (identical(other.subjectId, subjectId) ||
                other.subjectId == subjectId) &&
            (identical(other.subjectName, subjectName) ||
                other.subjectName == subjectName) &&
            (identical(other.maxMarks, maxMarks) ||
                other.maxMarks == maxMarks));
  }

  @override
  int get hashCode =>
      Object.hash(runtimeType, subjectId, subjectName, maxMarks);

  /// Create a copy of ExamSubject
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$ExamSubjectImplCopyWith<_$ExamSubjectImpl> get copyWith =>
      __$$ExamSubjectImplCopyWithImpl<_$ExamSubjectImpl>(this, _$identity);
}

abstract class _ExamSubject implements ExamSubject {
  const factory _ExamSubject({
    required final String subjectId,
    required final String subjectName,
    required final double maxMarks,
  }) = _$ExamSubjectImpl;

  @override
  String get subjectId;
  @override
  String get subjectName;
  @override
  double get maxMarks;

  /// Create a copy of ExamSubject
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$ExamSubjectImplCopyWith<_$ExamSubjectImpl> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
mixin _$Exam {
  String get id => throw _privateConstructorUsedError;
  String get schoolId => throw _privateConstructorUsedError;
  String get curriculumType => throw _privateConstructorUsedError;
  String get classId => throw _privateConstructorUsedError;
  String get className => throw _privateConstructorUsedError;
  String get termName => throw _privateConstructorUsedError;
  String get name => throw _privateConstructorUsedError;
  List<ExamSubject> get subjects => throw _privateConstructorUsedError;

  /// Locked exams are read-only (audit: classes/exams can be "Locked").
  bool get locked => throw _privateConstructorUsedError;

  /// When this exam sits in the calendar. The monthly performance report
  /// groups by it; the term report does not need it, because [termName]
  /// already places the exam. Null on rows created before it existed, which
  /// simply keeps them out of the monthly view.
  DateTime? get heldOn => throw _privateConstructorUsedError;

  /// Board only — the [BoardGroup] this exam is tied to (audit §B.3).
  String? get boardGroupId => throw _privateConstructorUsedError;

  /// Board / Cambridge only — the exam-type vocabulary that differs per
  /// curriculum (Assessment/Grand/Send Up… for Board; Quiz/Week/Mock/Final
  /// Term Result/Monthly for Cambridge). Null for Junior/Middle term exams.
  String? get examType => throw _privateConstructorUsedError;

  /// Create a copy of Exam
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $ExamCopyWith<Exam> get copyWith => throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $ExamCopyWith<$Res> {
  factory $ExamCopyWith(Exam value, $Res Function(Exam) then) =
      _$ExamCopyWithImpl<$Res, Exam>;
  @useResult
  $Res call({
    String id,
    String schoolId,
    String curriculumType,
    String classId,
    String className,
    String termName,
    String name,
    List<ExamSubject> subjects,
    bool locked,
    DateTime? heldOn,
    String? boardGroupId,
    String? examType,
  });
}

/// @nodoc
class _$ExamCopyWithImpl<$Res, $Val extends Exam>
    implements $ExamCopyWith<$Res> {
  _$ExamCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of Exam
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? schoolId = null,
    Object? curriculumType = null,
    Object? classId = null,
    Object? className = null,
    Object? termName = null,
    Object? name = null,
    Object? subjects = null,
    Object? locked = null,
    Object? heldOn = freezed,
    Object? boardGroupId = freezed,
    Object? examType = freezed,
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
            curriculumType: null == curriculumType
                ? _value.curriculumType
                : curriculumType // ignore: cast_nullable_to_non_nullable
                      as String,
            classId: null == classId
                ? _value.classId
                : classId // ignore: cast_nullable_to_non_nullable
                      as String,
            className: null == className
                ? _value.className
                : className // ignore: cast_nullable_to_non_nullable
                      as String,
            termName: null == termName
                ? _value.termName
                : termName // ignore: cast_nullable_to_non_nullable
                      as String,
            name: null == name
                ? _value.name
                : name // ignore: cast_nullable_to_non_nullable
                      as String,
            subjects: null == subjects
                ? _value.subjects
                : subjects // ignore: cast_nullable_to_non_nullable
                      as List<ExamSubject>,
            locked: null == locked
                ? _value.locked
                : locked // ignore: cast_nullable_to_non_nullable
                      as bool,
            heldOn: freezed == heldOn
                ? _value.heldOn
                : heldOn // ignore: cast_nullable_to_non_nullable
                      as DateTime?,
            boardGroupId: freezed == boardGroupId
                ? _value.boardGroupId
                : boardGroupId // ignore: cast_nullable_to_non_nullable
                      as String?,
            examType: freezed == examType
                ? _value.examType
                : examType // ignore: cast_nullable_to_non_nullable
                      as String?,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$ExamImplCopyWith<$Res> implements $ExamCopyWith<$Res> {
  factory _$$ExamImplCopyWith(
    _$ExamImpl value,
    $Res Function(_$ExamImpl) then,
  ) = __$$ExamImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String id,
    String schoolId,
    String curriculumType,
    String classId,
    String className,
    String termName,
    String name,
    List<ExamSubject> subjects,
    bool locked,
    DateTime? heldOn,
    String? boardGroupId,
    String? examType,
  });
}

/// @nodoc
class __$$ExamImplCopyWithImpl<$Res>
    extends _$ExamCopyWithImpl<$Res, _$ExamImpl>
    implements _$$ExamImplCopyWith<$Res> {
  __$$ExamImplCopyWithImpl(_$ExamImpl _value, $Res Function(_$ExamImpl) _then)
    : super(_value, _then);

  /// Create a copy of Exam
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? schoolId = null,
    Object? curriculumType = null,
    Object? classId = null,
    Object? className = null,
    Object? termName = null,
    Object? name = null,
    Object? subjects = null,
    Object? locked = null,
    Object? heldOn = freezed,
    Object? boardGroupId = freezed,
    Object? examType = freezed,
  }) {
    return _then(
      _$ExamImpl(
        id: null == id
            ? _value.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String,
        schoolId: null == schoolId
            ? _value.schoolId
            : schoolId // ignore: cast_nullable_to_non_nullable
                  as String,
        curriculumType: null == curriculumType
            ? _value.curriculumType
            : curriculumType // ignore: cast_nullable_to_non_nullable
                  as String,
        classId: null == classId
            ? _value.classId
            : classId // ignore: cast_nullable_to_non_nullable
                  as String,
        className: null == className
            ? _value.className
            : className // ignore: cast_nullable_to_non_nullable
                  as String,
        termName: null == termName
            ? _value.termName
            : termName // ignore: cast_nullable_to_non_nullable
                  as String,
        name: null == name
            ? _value.name
            : name // ignore: cast_nullable_to_non_nullable
                  as String,
        subjects: null == subjects
            ? _value._subjects
            : subjects // ignore: cast_nullable_to_non_nullable
                  as List<ExamSubject>,
        locked: null == locked
            ? _value.locked
            : locked // ignore: cast_nullable_to_non_nullable
                  as bool,
        heldOn: freezed == heldOn
            ? _value.heldOn
            : heldOn // ignore: cast_nullable_to_non_nullable
                  as DateTime?,
        boardGroupId: freezed == boardGroupId
            ? _value.boardGroupId
            : boardGroupId // ignore: cast_nullable_to_non_nullable
                  as String?,
        examType: freezed == examType
            ? _value.examType
            : examType // ignore: cast_nullable_to_non_nullable
                  as String?,
      ),
    );
  }
}

/// @nodoc

class _$ExamImpl implements _Exam {
  const _$ExamImpl({
    required this.id,
    required this.schoolId,
    required this.curriculumType,
    required this.classId,
    required this.className,
    required this.termName,
    required this.name,
    required final List<ExamSubject> subjects,
    this.locked = false,
    this.heldOn,
    this.boardGroupId,
    this.examType,
  }) : _subjects = subjects;

  @override
  final String id;
  @override
  final String schoolId;
  @override
  final String curriculumType;
  @override
  final String classId;
  @override
  final String className;
  @override
  final String termName;
  @override
  final String name;
  final List<ExamSubject> _subjects;
  @override
  List<ExamSubject> get subjects {
    if (_subjects is EqualUnmodifiableListView) return _subjects;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_subjects);
  }

  /// Locked exams are read-only (audit: classes/exams can be "Locked").
  @override
  @JsonKey()
  final bool locked;

  /// When this exam sits in the calendar. The monthly performance report
  /// groups by it; the term report does not need it, because [termName]
  /// already places the exam. Null on rows created before it existed, which
  /// simply keeps them out of the monthly view.
  @override
  final DateTime? heldOn;

  /// Board only — the [BoardGroup] this exam is tied to (audit §B.3).
  @override
  final String? boardGroupId;

  /// Board / Cambridge only — the exam-type vocabulary that differs per
  /// curriculum (Assessment/Grand/Send Up… for Board; Quiz/Week/Mock/Final
  /// Term Result/Monthly for Cambridge). Null for Junior/Middle term exams.
  @override
  final String? examType;

  @override
  String toString() {
    return 'Exam(id: $id, schoolId: $schoolId, curriculumType: $curriculumType, classId: $classId, className: $className, termName: $termName, name: $name, subjects: $subjects, locked: $locked, heldOn: $heldOn, boardGroupId: $boardGroupId, examType: $examType)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$ExamImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.schoolId, schoolId) ||
                other.schoolId == schoolId) &&
            (identical(other.curriculumType, curriculumType) ||
                other.curriculumType == curriculumType) &&
            (identical(other.classId, classId) || other.classId == classId) &&
            (identical(other.className, className) ||
                other.className == className) &&
            (identical(other.termName, termName) ||
                other.termName == termName) &&
            (identical(other.name, name) || other.name == name) &&
            const DeepCollectionEquality().equals(other._subjects, _subjects) &&
            (identical(other.locked, locked) || other.locked == locked) &&
            (identical(other.heldOn, heldOn) || other.heldOn == heldOn) &&
            (identical(other.boardGroupId, boardGroupId) ||
                other.boardGroupId == boardGroupId) &&
            (identical(other.examType, examType) ||
                other.examType == examType));
  }

  @override
  int get hashCode => Object.hash(
    runtimeType,
    id,
    schoolId,
    curriculumType,
    classId,
    className,
    termName,
    name,
    const DeepCollectionEquality().hash(_subjects),
    locked,
    heldOn,
    boardGroupId,
    examType,
  );

  /// Create a copy of Exam
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$ExamImplCopyWith<_$ExamImpl> get copyWith =>
      __$$ExamImplCopyWithImpl<_$ExamImpl>(this, _$identity);
}

abstract class _Exam implements Exam {
  const factory _Exam({
    required final String id,
    required final String schoolId,
    required final String curriculumType,
    required final String classId,
    required final String className,
    required final String termName,
    required final String name,
    required final List<ExamSubject> subjects,
    final bool locked,
    final DateTime? heldOn,
    final String? boardGroupId,
    final String? examType,
  }) = _$ExamImpl;

  @override
  String get id;
  @override
  String get schoolId;
  @override
  String get curriculumType;
  @override
  String get classId;
  @override
  String get className;
  @override
  String get termName;
  @override
  String get name;
  @override
  List<ExamSubject> get subjects;

  /// Locked exams are read-only (audit: classes/exams can be "Locked").
  @override
  bool get locked;

  /// When this exam sits in the calendar. The monthly performance report
  /// groups by it; the term report does not need it, because [termName]
  /// already places the exam. Null on rows created before it existed, which
  /// simply keeps them out of the monthly view.
  @override
  DateTime? get heldOn;

  /// Board only — the [BoardGroup] this exam is tied to (audit §B.3).
  @override
  String? get boardGroupId;

  /// Board / Cambridge only — the exam-type vocabulary that differs per
  /// curriculum (Assessment/Grand/Send Up… for Board; Quiz/Week/Mock/Final
  /// Term Result/Monthly for Cambridge). Null for Junior/Middle term exams.
  @override
  String? get examType;

  /// Create a copy of Exam
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$ExamImplCopyWith<_$ExamImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
