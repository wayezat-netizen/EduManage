// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'fee_challan_dto.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

FeeChallanDto _$FeeChallanDtoFromJson(Map<String, dynamic> json) {
  return _FeeChallanDto.fromJson(json);
}

/// @nodoc
mixin _$FeeChallanDto {
  String get id => throw _privateConstructorUsedError;
  @JsonKey(name: 'school_id')
  String get schoolId => throw _privateConstructorUsedError;
  @JsonKey(name: 'student_id')
  String get studentId => throw _privateConstructorUsedError;
  @JsonKey(name: 'student_name')
  String? get studentName => throw _privateConstructorUsedError;
  @JsonKey(name: 'class_name')
  String? get className => throw _privateConstructorUsedError;
  String get title => throw _privateConstructorUsedError;
  num get amount => throw _privateConstructorUsedError;
  @JsonKey(name: 'issue_date')
  DateTime get issueDate => throw _privateConstructorUsedError;
  @JsonKey(name: 'due_date')
  DateTime get dueDate => throw _privateConstructorUsedError;
  String get status => throw _privateConstructorUsedError;
  @JsonKey(name: 'paid_date')
  DateTime? get paidDate => throw _privateConstructorUsedError;

  /// Serializes this FeeChallanDto to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of FeeChallanDto
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $FeeChallanDtoCopyWith<FeeChallanDto> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $FeeChallanDtoCopyWith<$Res> {
  factory $FeeChallanDtoCopyWith(
    FeeChallanDto value,
    $Res Function(FeeChallanDto) then,
  ) = _$FeeChallanDtoCopyWithImpl<$Res, FeeChallanDto>;
  @useResult
  $Res call({
    String id,
    @JsonKey(name: 'school_id') String schoolId,
    @JsonKey(name: 'student_id') String studentId,
    @JsonKey(name: 'student_name') String? studentName,
    @JsonKey(name: 'class_name') String? className,
    String title,
    num amount,
    @JsonKey(name: 'issue_date') DateTime issueDate,
    @JsonKey(name: 'due_date') DateTime dueDate,
    String status,
    @JsonKey(name: 'paid_date') DateTime? paidDate,
  });
}

/// @nodoc
class _$FeeChallanDtoCopyWithImpl<$Res, $Val extends FeeChallanDto>
    implements $FeeChallanDtoCopyWith<$Res> {
  _$FeeChallanDtoCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of FeeChallanDto
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? schoolId = null,
    Object? studentId = null,
    Object? studentName = freezed,
    Object? className = freezed,
    Object? title = null,
    Object? amount = null,
    Object? issueDate = null,
    Object? dueDate = null,
    Object? status = null,
    Object? paidDate = freezed,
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
            studentId: null == studentId
                ? _value.studentId
                : studentId // ignore: cast_nullable_to_non_nullable
                      as String,
            studentName: freezed == studentName
                ? _value.studentName
                : studentName // ignore: cast_nullable_to_non_nullable
                      as String?,
            className: freezed == className
                ? _value.className
                : className // ignore: cast_nullable_to_non_nullable
                      as String?,
            title: null == title
                ? _value.title
                : title // ignore: cast_nullable_to_non_nullable
                      as String,
            amount: null == amount
                ? _value.amount
                : amount // ignore: cast_nullable_to_non_nullable
                      as num,
            issueDate: null == issueDate
                ? _value.issueDate
                : issueDate // ignore: cast_nullable_to_non_nullable
                      as DateTime,
            dueDate: null == dueDate
                ? _value.dueDate
                : dueDate // ignore: cast_nullable_to_non_nullable
                      as DateTime,
            status: null == status
                ? _value.status
                : status // ignore: cast_nullable_to_non_nullable
                      as String,
            paidDate: freezed == paidDate
                ? _value.paidDate
                : paidDate // ignore: cast_nullable_to_non_nullable
                      as DateTime?,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$FeeChallanDtoImplCopyWith<$Res>
    implements $FeeChallanDtoCopyWith<$Res> {
  factory _$$FeeChallanDtoImplCopyWith(
    _$FeeChallanDtoImpl value,
    $Res Function(_$FeeChallanDtoImpl) then,
  ) = __$$FeeChallanDtoImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String id,
    @JsonKey(name: 'school_id') String schoolId,
    @JsonKey(name: 'student_id') String studentId,
    @JsonKey(name: 'student_name') String? studentName,
    @JsonKey(name: 'class_name') String? className,
    String title,
    num amount,
    @JsonKey(name: 'issue_date') DateTime issueDate,
    @JsonKey(name: 'due_date') DateTime dueDate,
    String status,
    @JsonKey(name: 'paid_date') DateTime? paidDate,
  });
}

/// @nodoc
class __$$FeeChallanDtoImplCopyWithImpl<$Res>
    extends _$FeeChallanDtoCopyWithImpl<$Res, _$FeeChallanDtoImpl>
    implements _$$FeeChallanDtoImplCopyWith<$Res> {
  __$$FeeChallanDtoImplCopyWithImpl(
    _$FeeChallanDtoImpl _value,
    $Res Function(_$FeeChallanDtoImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of FeeChallanDto
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? schoolId = null,
    Object? studentId = null,
    Object? studentName = freezed,
    Object? className = freezed,
    Object? title = null,
    Object? amount = null,
    Object? issueDate = null,
    Object? dueDate = null,
    Object? status = null,
    Object? paidDate = freezed,
  }) {
    return _then(
      _$FeeChallanDtoImpl(
        id: null == id
            ? _value.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String,
        schoolId: null == schoolId
            ? _value.schoolId
            : schoolId // ignore: cast_nullable_to_non_nullable
                  as String,
        studentId: null == studentId
            ? _value.studentId
            : studentId // ignore: cast_nullable_to_non_nullable
                  as String,
        studentName: freezed == studentName
            ? _value.studentName
            : studentName // ignore: cast_nullable_to_non_nullable
                  as String?,
        className: freezed == className
            ? _value.className
            : className // ignore: cast_nullable_to_non_nullable
                  as String?,
        title: null == title
            ? _value.title
            : title // ignore: cast_nullable_to_non_nullable
                  as String,
        amount: null == amount
            ? _value.amount
            : amount // ignore: cast_nullable_to_non_nullable
                  as num,
        issueDate: null == issueDate
            ? _value.issueDate
            : issueDate // ignore: cast_nullable_to_non_nullable
                  as DateTime,
        dueDate: null == dueDate
            ? _value.dueDate
            : dueDate // ignore: cast_nullable_to_non_nullable
                  as DateTime,
        status: null == status
            ? _value.status
            : status // ignore: cast_nullable_to_non_nullable
                  as String,
        paidDate: freezed == paidDate
            ? _value.paidDate
            : paidDate // ignore: cast_nullable_to_non_nullable
                  as DateTime?,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$FeeChallanDtoImpl extends _FeeChallanDto {
  const _$FeeChallanDtoImpl({
    required this.id,
    @JsonKey(name: 'school_id') required this.schoolId,
    @JsonKey(name: 'student_id') required this.studentId,
    @JsonKey(name: 'student_name') this.studentName,
    @JsonKey(name: 'class_name') this.className,
    required this.title,
    required this.amount,
    @JsonKey(name: 'issue_date') required this.issueDate,
    @JsonKey(name: 'due_date') required this.dueDate,
    required this.status,
    @JsonKey(name: 'paid_date') this.paidDate,
  }) : super._();

  factory _$FeeChallanDtoImpl.fromJson(Map<String, dynamic> json) =>
      _$$FeeChallanDtoImplFromJson(json);

  @override
  final String id;
  @override
  @JsonKey(name: 'school_id')
  final String schoolId;
  @override
  @JsonKey(name: 'student_id')
  final String studentId;
  @override
  @JsonKey(name: 'student_name')
  final String? studentName;
  @override
  @JsonKey(name: 'class_name')
  final String? className;
  @override
  final String title;
  @override
  final num amount;
  @override
  @JsonKey(name: 'issue_date')
  final DateTime issueDate;
  @override
  @JsonKey(name: 'due_date')
  final DateTime dueDate;
  @override
  final String status;
  @override
  @JsonKey(name: 'paid_date')
  final DateTime? paidDate;

  @override
  String toString() {
    return 'FeeChallanDto(id: $id, schoolId: $schoolId, studentId: $studentId, studentName: $studentName, className: $className, title: $title, amount: $amount, issueDate: $issueDate, dueDate: $dueDate, status: $status, paidDate: $paidDate)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$FeeChallanDtoImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.schoolId, schoolId) ||
                other.schoolId == schoolId) &&
            (identical(other.studentId, studentId) ||
                other.studentId == studentId) &&
            (identical(other.studentName, studentName) ||
                other.studentName == studentName) &&
            (identical(other.className, className) ||
                other.className == className) &&
            (identical(other.title, title) || other.title == title) &&
            (identical(other.amount, amount) || other.amount == amount) &&
            (identical(other.issueDate, issueDate) ||
                other.issueDate == issueDate) &&
            (identical(other.dueDate, dueDate) || other.dueDate == dueDate) &&
            (identical(other.status, status) || other.status == status) &&
            (identical(other.paidDate, paidDate) ||
                other.paidDate == paidDate));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
    runtimeType,
    id,
    schoolId,
    studentId,
    studentName,
    className,
    title,
    amount,
    issueDate,
    dueDate,
    status,
    paidDate,
  );

  /// Create a copy of FeeChallanDto
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$FeeChallanDtoImplCopyWith<_$FeeChallanDtoImpl> get copyWith =>
      __$$FeeChallanDtoImplCopyWithImpl<_$FeeChallanDtoImpl>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$FeeChallanDtoImplToJson(this);
  }
}

abstract class _FeeChallanDto extends FeeChallanDto {
  const factory _FeeChallanDto({
    required final String id,
    @JsonKey(name: 'school_id') required final String schoolId,
    @JsonKey(name: 'student_id') required final String studentId,
    @JsonKey(name: 'student_name') final String? studentName,
    @JsonKey(name: 'class_name') final String? className,
    required final String title,
    required final num amount,
    @JsonKey(name: 'issue_date') required final DateTime issueDate,
    @JsonKey(name: 'due_date') required final DateTime dueDate,
    required final String status,
    @JsonKey(name: 'paid_date') final DateTime? paidDate,
  }) = _$FeeChallanDtoImpl;
  const _FeeChallanDto._() : super._();

  factory _FeeChallanDto.fromJson(Map<String, dynamic> json) =
      _$FeeChallanDtoImpl.fromJson;

  @override
  String get id;
  @override
  @JsonKey(name: 'school_id')
  String get schoolId;
  @override
  @JsonKey(name: 'student_id')
  String get studentId;
  @override
  @JsonKey(name: 'student_name')
  String? get studentName;
  @override
  @JsonKey(name: 'class_name')
  String? get className;
  @override
  String get title;
  @override
  num get amount;
  @override
  @JsonKey(name: 'issue_date')
  DateTime get issueDate;
  @override
  @JsonKey(name: 'due_date')
  DateTime get dueDate;
  @override
  String get status;
  @override
  @JsonKey(name: 'paid_date')
  DateTime? get paidDate;

  /// Create a copy of FeeChallanDto
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$FeeChallanDtoImplCopyWith<_$FeeChallanDtoImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
