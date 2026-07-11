// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'fee_plan.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

/// @nodoc
mixin _$FeePlan {
  String get id => throw _privateConstructorUsedError;
  String get schoolId => throw _privateConstructorUsedError;
  PlanScope get scope => throw _privateConstructorUsedError;
  String get className =>
      throw _privateConstructorUsedError; // Present depending on [scope]: class plans carry [classId] only; student
  // plans carry [studentId] + [studentName].
  String? get classId => throw _privateConstructorUsedError;
  String? get studentId => throw _privateConstructorUsedError;
  String? get studentName =>
      throw _privateConstructorUsedError; // ── Fee categories (audit §B.4) ────────────────────────────────────────
  double get admission => throw _privateConstructorUsedError;
  double get annual => throw _privateConstructorUsedError;
  double get security => throw _privateConstructorUsedError;
  double get tuition => throw _privateConstructorUsedError;
  double get lab => throw _privateConstructorUsedError;
  double get sport => throw _privateConstructorUsedError;
  double get exam => throw _privateConstructorUsedError;
  double get other => throw _privateConstructorUsedError;

  /// Late fee / fine — audit Part-E decision 6 (the reference site had none).
  double get lateFee => throw _privateConstructorUsedError;

  /// Class-plan only: annual fee escalation, per audit §B.4's unique field.
  double? get increaseFeePercent => throw _privateConstructorUsedError;

  /// Student-plan only: number of installments the plan is split into.
  int? get installments => throw _privateConstructorUsedError;

  /// Create a copy of FeePlan
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $FeePlanCopyWith<FeePlan> get copyWith => throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $FeePlanCopyWith<$Res> {
  factory $FeePlanCopyWith(FeePlan value, $Res Function(FeePlan) then) =
      _$FeePlanCopyWithImpl<$Res, FeePlan>;
  @useResult
  $Res call({
    String id,
    String schoolId,
    PlanScope scope,
    String className,
    String? classId,
    String? studentId,
    String? studentName,
    double admission,
    double annual,
    double security,
    double tuition,
    double lab,
    double sport,
    double exam,
    double other,
    double lateFee,
    double? increaseFeePercent,
    int? installments,
  });
}

/// @nodoc
class _$FeePlanCopyWithImpl<$Res, $Val extends FeePlan>
    implements $FeePlanCopyWith<$Res> {
  _$FeePlanCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of FeePlan
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? schoolId = null,
    Object? scope = null,
    Object? className = null,
    Object? classId = freezed,
    Object? studentId = freezed,
    Object? studentName = freezed,
    Object? admission = null,
    Object? annual = null,
    Object? security = null,
    Object? tuition = null,
    Object? lab = null,
    Object? sport = null,
    Object? exam = null,
    Object? other = null,
    Object? lateFee = null,
    Object? increaseFeePercent = freezed,
    Object? installments = freezed,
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
            scope: null == scope
                ? _value.scope
                : scope // ignore: cast_nullable_to_non_nullable
                      as PlanScope,
            className: null == className
                ? _value.className
                : className // ignore: cast_nullable_to_non_nullable
                      as String,
            classId: freezed == classId
                ? _value.classId
                : classId // ignore: cast_nullable_to_non_nullable
                      as String?,
            studentId: freezed == studentId
                ? _value.studentId
                : studentId // ignore: cast_nullable_to_non_nullable
                      as String?,
            studentName: freezed == studentName
                ? _value.studentName
                : studentName // ignore: cast_nullable_to_non_nullable
                      as String?,
            admission: null == admission
                ? _value.admission
                : admission // ignore: cast_nullable_to_non_nullable
                      as double,
            annual: null == annual
                ? _value.annual
                : annual // ignore: cast_nullable_to_non_nullable
                      as double,
            security: null == security
                ? _value.security
                : security // ignore: cast_nullable_to_non_nullable
                      as double,
            tuition: null == tuition
                ? _value.tuition
                : tuition // ignore: cast_nullable_to_non_nullable
                      as double,
            lab: null == lab
                ? _value.lab
                : lab // ignore: cast_nullable_to_non_nullable
                      as double,
            sport: null == sport
                ? _value.sport
                : sport // ignore: cast_nullable_to_non_nullable
                      as double,
            exam: null == exam
                ? _value.exam
                : exam // ignore: cast_nullable_to_non_nullable
                      as double,
            other: null == other
                ? _value.other
                : other // ignore: cast_nullable_to_non_nullable
                      as double,
            lateFee: null == lateFee
                ? _value.lateFee
                : lateFee // ignore: cast_nullable_to_non_nullable
                      as double,
            increaseFeePercent: freezed == increaseFeePercent
                ? _value.increaseFeePercent
                : increaseFeePercent // ignore: cast_nullable_to_non_nullable
                      as double?,
            installments: freezed == installments
                ? _value.installments
                : installments // ignore: cast_nullable_to_non_nullable
                      as int?,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$FeePlanImplCopyWith<$Res> implements $FeePlanCopyWith<$Res> {
  factory _$$FeePlanImplCopyWith(
    _$FeePlanImpl value,
    $Res Function(_$FeePlanImpl) then,
  ) = __$$FeePlanImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String id,
    String schoolId,
    PlanScope scope,
    String className,
    String? classId,
    String? studentId,
    String? studentName,
    double admission,
    double annual,
    double security,
    double tuition,
    double lab,
    double sport,
    double exam,
    double other,
    double lateFee,
    double? increaseFeePercent,
    int? installments,
  });
}

/// @nodoc
class __$$FeePlanImplCopyWithImpl<$Res>
    extends _$FeePlanCopyWithImpl<$Res, _$FeePlanImpl>
    implements _$$FeePlanImplCopyWith<$Res> {
  __$$FeePlanImplCopyWithImpl(
    _$FeePlanImpl _value,
    $Res Function(_$FeePlanImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of FeePlan
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? schoolId = null,
    Object? scope = null,
    Object? className = null,
    Object? classId = freezed,
    Object? studentId = freezed,
    Object? studentName = freezed,
    Object? admission = null,
    Object? annual = null,
    Object? security = null,
    Object? tuition = null,
    Object? lab = null,
    Object? sport = null,
    Object? exam = null,
    Object? other = null,
    Object? lateFee = null,
    Object? increaseFeePercent = freezed,
    Object? installments = freezed,
  }) {
    return _then(
      _$FeePlanImpl(
        id: null == id
            ? _value.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String,
        schoolId: null == schoolId
            ? _value.schoolId
            : schoolId // ignore: cast_nullable_to_non_nullable
                  as String,
        scope: null == scope
            ? _value.scope
            : scope // ignore: cast_nullable_to_non_nullable
                  as PlanScope,
        className: null == className
            ? _value.className
            : className // ignore: cast_nullable_to_non_nullable
                  as String,
        classId: freezed == classId
            ? _value.classId
            : classId // ignore: cast_nullable_to_non_nullable
                  as String?,
        studentId: freezed == studentId
            ? _value.studentId
            : studentId // ignore: cast_nullable_to_non_nullable
                  as String?,
        studentName: freezed == studentName
            ? _value.studentName
            : studentName // ignore: cast_nullable_to_non_nullable
                  as String?,
        admission: null == admission
            ? _value.admission
            : admission // ignore: cast_nullable_to_non_nullable
                  as double,
        annual: null == annual
            ? _value.annual
            : annual // ignore: cast_nullable_to_non_nullable
                  as double,
        security: null == security
            ? _value.security
            : security // ignore: cast_nullable_to_non_nullable
                  as double,
        tuition: null == tuition
            ? _value.tuition
            : tuition // ignore: cast_nullable_to_non_nullable
                  as double,
        lab: null == lab
            ? _value.lab
            : lab // ignore: cast_nullable_to_non_nullable
                  as double,
        sport: null == sport
            ? _value.sport
            : sport // ignore: cast_nullable_to_non_nullable
                  as double,
        exam: null == exam
            ? _value.exam
            : exam // ignore: cast_nullable_to_non_nullable
                  as double,
        other: null == other
            ? _value.other
            : other // ignore: cast_nullable_to_non_nullable
                  as double,
        lateFee: null == lateFee
            ? _value.lateFee
            : lateFee // ignore: cast_nullable_to_non_nullable
                  as double,
        increaseFeePercent: freezed == increaseFeePercent
            ? _value.increaseFeePercent
            : increaseFeePercent // ignore: cast_nullable_to_non_nullable
                  as double?,
        installments: freezed == installments
            ? _value.installments
            : installments // ignore: cast_nullable_to_non_nullable
                  as int?,
      ),
    );
  }
}

/// @nodoc

class _$FeePlanImpl extends _FeePlan {
  const _$FeePlanImpl({
    required this.id,
    required this.schoolId,
    required this.scope,
    required this.className,
    this.classId,
    this.studentId,
    this.studentName,
    this.admission = 0,
    this.annual = 0,
    this.security = 0,
    this.tuition = 0,
    this.lab = 0,
    this.sport = 0,
    this.exam = 0,
    this.other = 0,
    this.lateFee = 0,
    this.increaseFeePercent,
    this.installments,
  }) : super._();

  @override
  final String id;
  @override
  final String schoolId;
  @override
  final PlanScope scope;
  @override
  final String className;
  // Present depending on [scope]: class plans carry [classId] only; student
  // plans carry [studentId] + [studentName].
  @override
  final String? classId;
  @override
  final String? studentId;
  @override
  final String? studentName;
  // ── Fee categories (audit §B.4) ────────────────────────────────────────
  @override
  @JsonKey()
  final double admission;
  @override
  @JsonKey()
  final double annual;
  @override
  @JsonKey()
  final double security;
  @override
  @JsonKey()
  final double tuition;
  @override
  @JsonKey()
  final double lab;
  @override
  @JsonKey()
  final double sport;
  @override
  @JsonKey()
  final double exam;
  @override
  @JsonKey()
  final double other;

  /// Late fee / fine — audit Part-E decision 6 (the reference site had none).
  @override
  @JsonKey()
  final double lateFee;

  /// Class-plan only: annual fee escalation, per audit §B.4's unique field.
  @override
  final double? increaseFeePercent;

  /// Student-plan only: number of installments the plan is split into.
  @override
  final int? installments;

  @override
  String toString() {
    return 'FeePlan(id: $id, schoolId: $schoolId, scope: $scope, className: $className, classId: $classId, studentId: $studentId, studentName: $studentName, admission: $admission, annual: $annual, security: $security, tuition: $tuition, lab: $lab, sport: $sport, exam: $exam, other: $other, lateFee: $lateFee, increaseFeePercent: $increaseFeePercent, installments: $installments)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$FeePlanImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.schoolId, schoolId) ||
                other.schoolId == schoolId) &&
            (identical(other.scope, scope) || other.scope == scope) &&
            (identical(other.className, className) ||
                other.className == className) &&
            (identical(other.classId, classId) || other.classId == classId) &&
            (identical(other.studentId, studentId) ||
                other.studentId == studentId) &&
            (identical(other.studentName, studentName) ||
                other.studentName == studentName) &&
            (identical(other.admission, admission) ||
                other.admission == admission) &&
            (identical(other.annual, annual) || other.annual == annual) &&
            (identical(other.security, security) ||
                other.security == security) &&
            (identical(other.tuition, tuition) || other.tuition == tuition) &&
            (identical(other.lab, lab) || other.lab == lab) &&
            (identical(other.sport, sport) || other.sport == sport) &&
            (identical(other.exam, exam) || other.exam == exam) &&
            (identical(other.other, this.other) || other.other == this.other) &&
            (identical(other.lateFee, lateFee) || other.lateFee == lateFee) &&
            (identical(other.increaseFeePercent, increaseFeePercent) ||
                other.increaseFeePercent == increaseFeePercent) &&
            (identical(other.installments, installments) ||
                other.installments == installments));
  }

  @override
  int get hashCode => Object.hash(
    runtimeType,
    id,
    schoolId,
    scope,
    className,
    classId,
    studentId,
    studentName,
    admission,
    annual,
    security,
    tuition,
    lab,
    sport,
    exam,
    other,
    lateFee,
    increaseFeePercent,
    installments,
  );

  /// Create a copy of FeePlan
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$FeePlanImplCopyWith<_$FeePlanImpl> get copyWith =>
      __$$FeePlanImplCopyWithImpl<_$FeePlanImpl>(this, _$identity);
}

abstract class _FeePlan extends FeePlan {
  const factory _FeePlan({
    required final String id,
    required final String schoolId,
    required final PlanScope scope,
    required final String className,
    final String? classId,
    final String? studentId,
    final String? studentName,
    final double admission,
    final double annual,
    final double security,
    final double tuition,
    final double lab,
    final double sport,
    final double exam,
    final double other,
    final double lateFee,
    final double? increaseFeePercent,
    final int? installments,
  }) = _$FeePlanImpl;
  const _FeePlan._() : super._();

  @override
  String get id;
  @override
  String get schoolId;
  @override
  PlanScope get scope;
  @override
  String get className; // Present depending on [scope]: class plans carry [classId] only; student
  // plans carry [studentId] + [studentName].
  @override
  String? get classId;
  @override
  String? get studentId;
  @override
  String? get studentName; // ── Fee categories (audit §B.4) ────────────────────────────────────────
  @override
  double get admission;
  @override
  double get annual;
  @override
  double get security;
  @override
  double get tuition;
  @override
  double get lab;
  @override
  double get sport;
  @override
  double get exam;
  @override
  double get other;

  /// Late fee / fine — audit Part-E decision 6 (the reference site had none).
  @override
  double get lateFee;

  /// Class-plan only: annual fee escalation, per audit §B.4's unique field.
  @override
  double? get increaseFeePercent;

  /// Student-plan only: number of installments the plan is split into.
  @override
  int? get installments;

  /// Create a copy of FeePlan
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$FeePlanImplCopyWith<_$FeePlanImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
