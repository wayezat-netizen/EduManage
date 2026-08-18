// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'fee_challan.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

/// @nodoc
mixin _$FeeChallan {
  String get id => throw _privateConstructorUsedError;
  String get schoolId => throw _privateConstructorUsedError;
  String get studentId => throw _privateConstructorUsedError;
  String get studentName => throw _privateConstructorUsedError;
  String get className => throw _privateConstructorUsedError;
  String get title => throw _privateConstructorUsedError;
  double get amount => throw _privateConstructorUsedError;
  DateTime get issueDate => throw _privateConstructorUsedError;
  DateTime get dueDate => throw _privateConstructorUsedError;
  String get status => throw _privateConstructorUsedError;
  DateTime? get paidDate => throw _privateConstructorUsedError;
  String? get challanNo => throw _privateConstructorUsedError;
  int? get installmentNumber => throw _privateConstructorUsedError;
  String? get feePlanId =>
      throw _privateConstructorUsedError; // ---- Printed challan details (used by the PDF renderer) -----------------
  String? get contactNo => throw _privateConstructorUsedError;
  String? get guardianCnic => throw _privateConstructorUsedError;
  String? get schoolAccountNo => throw _privateConstructorUsedError;
  String? get footerNote =>
      throw _privateConstructorUsedError; // ---- Settlement (audit §5 "Challan lifecycle") --------------------------
  /// Total received against this challan so far. A school counter takes part
  /// payments, so settlement is a running figure, not a boolean.
  double get amountPaid => throw _privateConstructorUsedError;

  /// Unpaid balance carried in from an earlier challan. Real schools roll a
  /// shortfall onto the next month's bill rather than leaving two live
  /// challans competing for the same rupees.
  double get arrears => throw _privateConstructorUsedError;

  /// Set on the challan whose balance was rolled forward, pointing at the
  /// challan that absorbed it — so the trail is followable in both
  /// directions.
  String? get carriedToChallanId => throw _privateConstructorUsedError;

  /// The billing month this challan covers, as `yyyy-MM`. Month-end runs use
  /// it to tell "already issued" from "needs issuing".
  String? get billingPeriod => throw _privateConstructorUsedError;

  /// Create a copy of FeeChallan
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $FeeChallanCopyWith<FeeChallan> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $FeeChallanCopyWith<$Res> {
  factory $FeeChallanCopyWith(
    FeeChallan value,
    $Res Function(FeeChallan) then,
  ) = _$FeeChallanCopyWithImpl<$Res, FeeChallan>;
  @useResult
  $Res call({
    String id,
    String schoolId,
    String studentId,
    String studentName,
    String className,
    String title,
    double amount,
    DateTime issueDate,
    DateTime dueDate,
    String status,
    DateTime? paidDate,
    String? challanNo,
    int? installmentNumber,
    String? feePlanId,
    String? contactNo,
    String? guardianCnic,
    String? schoolAccountNo,
    String? footerNote,
    double amountPaid,
    double arrears,
    String? carriedToChallanId,
    String? billingPeriod,
  });
}

/// @nodoc
class _$FeeChallanCopyWithImpl<$Res, $Val extends FeeChallan>
    implements $FeeChallanCopyWith<$Res> {
  _$FeeChallanCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of FeeChallan
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? schoolId = null,
    Object? studentId = null,
    Object? studentName = null,
    Object? className = null,
    Object? title = null,
    Object? amount = null,
    Object? issueDate = null,
    Object? dueDate = null,
    Object? status = null,
    Object? paidDate = freezed,
    Object? challanNo = freezed,
    Object? installmentNumber = freezed,
    Object? feePlanId = freezed,
    Object? contactNo = freezed,
    Object? guardianCnic = freezed,
    Object? schoolAccountNo = freezed,
    Object? footerNote = freezed,
    Object? amountPaid = null,
    Object? arrears = null,
    Object? carriedToChallanId = freezed,
    Object? billingPeriod = freezed,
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
            studentName: null == studentName
                ? _value.studentName
                : studentName // ignore: cast_nullable_to_non_nullable
                      as String,
            className: null == className
                ? _value.className
                : className // ignore: cast_nullable_to_non_nullable
                      as String,
            title: null == title
                ? _value.title
                : title // ignore: cast_nullable_to_non_nullable
                      as String,
            amount: null == amount
                ? _value.amount
                : amount // ignore: cast_nullable_to_non_nullable
                      as double,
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
            challanNo: freezed == challanNo
                ? _value.challanNo
                : challanNo // ignore: cast_nullable_to_non_nullable
                      as String?,
            installmentNumber: freezed == installmentNumber
                ? _value.installmentNumber
                : installmentNumber // ignore: cast_nullable_to_non_nullable
                      as int?,
            feePlanId: freezed == feePlanId
                ? _value.feePlanId
                : feePlanId // ignore: cast_nullable_to_non_nullable
                      as String?,
            contactNo: freezed == contactNo
                ? _value.contactNo
                : contactNo // ignore: cast_nullable_to_non_nullable
                      as String?,
            guardianCnic: freezed == guardianCnic
                ? _value.guardianCnic
                : guardianCnic // ignore: cast_nullable_to_non_nullable
                      as String?,
            schoolAccountNo: freezed == schoolAccountNo
                ? _value.schoolAccountNo
                : schoolAccountNo // ignore: cast_nullable_to_non_nullable
                      as String?,
            footerNote: freezed == footerNote
                ? _value.footerNote
                : footerNote // ignore: cast_nullable_to_non_nullable
                      as String?,
            amountPaid: null == amountPaid
                ? _value.amountPaid
                : amountPaid // ignore: cast_nullable_to_non_nullable
                      as double,
            arrears: null == arrears
                ? _value.arrears
                : arrears // ignore: cast_nullable_to_non_nullable
                      as double,
            carriedToChallanId: freezed == carriedToChallanId
                ? _value.carriedToChallanId
                : carriedToChallanId // ignore: cast_nullable_to_non_nullable
                      as String?,
            billingPeriod: freezed == billingPeriod
                ? _value.billingPeriod
                : billingPeriod // ignore: cast_nullable_to_non_nullable
                      as String?,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$FeeChallanImplCopyWith<$Res>
    implements $FeeChallanCopyWith<$Res> {
  factory _$$FeeChallanImplCopyWith(
    _$FeeChallanImpl value,
    $Res Function(_$FeeChallanImpl) then,
  ) = __$$FeeChallanImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String id,
    String schoolId,
    String studentId,
    String studentName,
    String className,
    String title,
    double amount,
    DateTime issueDate,
    DateTime dueDate,
    String status,
    DateTime? paidDate,
    String? challanNo,
    int? installmentNumber,
    String? feePlanId,
    String? contactNo,
    String? guardianCnic,
    String? schoolAccountNo,
    String? footerNote,
    double amountPaid,
    double arrears,
    String? carriedToChallanId,
    String? billingPeriod,
  });
}

/// @nodoc
class __$$FeeChallanImplCopyWithImpl<$Res>
    extends _$FeeChallanCopyWithImpl<$Res, _$FeeChallanImpl>
    implements _$$FeeChallanImplCopyWith<$Res> {
  __$$FeeChallanImplCopyWithImpl(
    _$FeeChallanImpl _value,
    $Res Function(_$FeeChallanImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of FeeChallan
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? schoolId = null,
    Object? studentId = null,
    Object? studentName = null,
    Object? className = null,
    Object? title = null,
    Object? amount = null,
    Object? issueDate = null,
    Object? dueDate = null,
    Object? status = null,
    Object? paidDate = freezed,
    Object? challanNo = freezed,
    Object? installmentNumber = freezed,
    Object? feePlanId = freezed,
    Object? contactNo = freezed,
    Object? guardianCnic = freezed,
    Object? schoolAccountNo = freezed,
    Object? footerNote = freezed,
    Object? amountPaid = null,
    Object? arrears = null,
    Object? carriedToChallanId = freezed,
    Object? billingPeriod = freezed,
  }) {
    return _then(
      _$FeeChallanImpl(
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
        studentName: null == studentName
            ? _value.studentName
            : studentName // ignore: cast_nullable_to_non_nullable
                  as String,
        className: null == className
            ? _value.className
            : className // ignore: cast_nullable_to_non_nullable
                  as String,
        title: null == title
            ? _value.title
            : title // ignore: cast_nullable_to_non_nullable
                  as String,
        amount: null == amount
            ? _value.amount
            : amount // ignore: cast_nullable_to_non_nullable
                  as double,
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
        challanNo: freezed == challanNo
            ? _value.challanNo
            : challanNo // ignore: cast_nullable_to_non_nullable
                  as String?,
        installmentNumber: freezed == installmentNumber
            ? _value.installmentNumber
            : installmentNumber // ignore: cast_nullable_to_non_nullable
                  as int?,
        feePlanId: freezed == feePlanId
            ? _value.feePlanId
            : feePlanId // ignore: cast_nullable_to_non_nullable
                  as String?,
        contactNo: freezed == contactNo
            ? _value.contactNo
            : contactNo // ignore: cast_nullable_to_non_nullable
                  as String?,
        guardianCnic: freezed == guardianCnic
            ? _value.guardianCnic
            : guardianCnic // ignore: cast_nullable_to_non_nullable
                  as String?,
        schoolAccountNo: freezed == schoolAccountNo
            ? _value.schoolAccountNo
            : schoolAccountNo // ignore: cast_nullable_to_non_nullable
                  as String?,
        footerNote: freezed == footerNote
            ? _value.footerNote
            : footerNote // ignore: cast_nullable_to_non_nullable
                  as String?,
        amountPaid: null == amountPaid
            ? _value.amountPaid
            : amountPaid // ignore: cast_nullable_to_non_nullable
                  as double,
        arrears: null == arrears
            ? _value.arrears
            : arrears // ignore: cast_nullable_to_non_nullable
                  as double,
        carriedToChallanId: freezed == carriedToChallanId
            ? _value.carriedToChallanId
            : carriedToChallanId // ignore: cast_nullable_to_non_nullable
                  as String?,
        billingPeriod: freezed == billingPeriod
            ? _value.billingPeriod
            : billingPeriod // ignore: cast_nullable_to_non_nullable
                  as String?,
      ),
    );
  }
}

/// @nodoc

class _$FeeChallanImpl extends _FeeChallan {
  const _$FeeChallanImpl({
    required this.id,
    required this.schoolId,
    required this.studentId,
    required this.studentName,
    required this.className,
    required this.title,
    required this.amount,
    required this.issueDate,
    required this.dueDate,
    required this.status,
    this.paidDate,
    this.challanNo,
    this.installmentNumber,
    this.feePlanId,
    this.contactNo,
    this.guardianCnic,
    this.schoolAccountNo,
    this.footerNote,
    this.amountPaid = 0,
    this.arrears = 0,
    this.carriedToChallanId,
    this.billingPeriod,
  }) : super._();

  @override
  final String id;
  @override
  final String schoolId;
  @override
  final String studentId;
  @override
  final String studentName;
  @override
  final String className;
  @override
  final String title;
  @override
  final double amount;
  @override
  final DateTime issueDate;
  @override
  final DateTime dueDate;
  @override
  final String status;
  @override
  final DateTime? paidDate;
  @override
  final String? challanNo;
  @override
  final int? installmentNumber;
  @override
  final String? feePlanId;
  // ---- Printed challan details (used by the PDF renderer) -----------------
  @override
  final String? contactNo;
  @override
  final String? guardianCnic;
  @override
  final String? schoolAccountNo;
  @override
  final String? footerNote;
  // ---- Settlement (audit §5 "Challan lifecycle") --------------------------
  /// Total received against this challan so far. A school counter takes part
  /// payments, so settlement is a running figure, not a boolean.
  @override
  @JsonKey()
  final double amountPaid;

  /// Unpaid balance carried in from an earlier challan. Real schools roll a
  /// shortfall onto the next month's bill rather than leaving two live
  /// challans competing for the same rupees.
  @override
  @JsonKey()
  final double arrears;

  /// Set on the challan whose balance was rolled forward, pointing at the
  /// challan that absorbed it — so the trail is followable in both
  /// directions.
  @override
  final String? carriedToChallanId;

  /// The billing month this challan covers, as `yyyy-MM`. Month-end runs use
  /// it to tell "already issued" from "needs issuing".
  @override
  final String? billingPeriod;

  @override
  String toString() {
    return 'FeeChallan(id: $id, schoolId: $schoolId, studentId: $studentId, studentName: $studentName, className: $className, title: $title, amount: $amount, issueDate: $issueDate, dueDate: $dueDate, status: $status, paidDate: $paidDate, challanNo: $challanNo, installmentNumber: $installmentNumber, feePlanId: $feePlanId, contactNo: $contactNo, guardianCnic: $guardianCnic, schoolAccountNo: $schoolAccountNo, footerNote: $footerNote, amountPaid: $amountPaid, arrears: $arrears, carriedToChallanId: $carriedToChallanId, billingPeriod: $billingPeriod)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$FeeChallanImpl &&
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
                other.paidDate == paidDate) &&
            (identical(other.challanNo, challanNo) ||
                other.challanNo == challanNo) &&
            (identical(other.installmentNumber, installmentNumber) ||
                other.installmentNumber == installmentNumber) &&
            (identical(other.feePlanId, feePlanId) ||
                other.feePlanId == feePlanId) &&
            (identical(other.contactNo, contactNo) ||
                other.contactNo == contactNo) &&
            (identical(other.guardianCnic, guardianCnic) ||
                other.guardianCnic == guardianCnic) &&
            (identical(other.schoolAccountNo, schoolAccountNo) ||
                other.schoolAccountNo == schoolAccountNo) &&
            (identical(other.footerNote, footerNote) ||
                other.footerNote == footerNote) &&
            (identical(other.amountPaid, amountPaid) ||
                other.amountPaid == amountPaid) &&
            (identical(other.arrears, arrears) || other.arrears == arrears) &&
            (identical(other.carriedToChallanId, carriedToChallanId) ||
                other.carriedToChallanId == carriedToChallanId) &&
            (identical(other.billingPeriod, billingPeriod) ||
                other.billingPeriod == billingPeriod));
  }

  @override
  int get hashCode => Object.hashAll([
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
    challanNo,
    installmentNumber,
    feePlanId,
    contactNo,
    guardianCnic,
    schoolAccountNo,
    footerNote,
    amountPaid,
    arrears,
    carriedToChallanId,
    billingPeriod,
  ]);

  /// Create a copy of FeeChallan
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$FeeChallanImplCopyWith<_$FeeChallanImpl> get copyWith =>
      __$$FeeChallanImplCopyWithImpl<_$FeeChallanImpl>(this, _$identity);
}

abstract class _FeeChallan extends FeeChallan {
  const factory _FeeChallan({
    required final String id,
    required final String schoolId,
    required final String studentId,
    required final String studentName,
    required final String className,
    required final String title,
    required final double amount,
    required final DateTime issueDate,
    required final DateTime dueDate,
    required final String status,
    final DateTime? paidDate,
    final String? challanNo,
    final int? installmentNumber,
    final String? feePlanId,
    final String? contactNo,
    final String? guardianCnic,
    final String? schoolAccountNo,
    final String? footerNote,
    final double amountPaid,
    final double arrears,
    final String? carriedToChallanId,
    final String? billingPeriod,
  }) = _$FeeChallanImpl;
  const _FeeChallan._() : super._();

  @override
  String get id;
  @override
  String get schoolId;
  @override
  String get studentId;
  @override
  String get studentName;
  @override
  String get className;
  @override
  String get title;
  @override
  double get amount;
  @override
  DateTime get issueDate;
  @override
  DateTime get dueDate;
  @override
  String get status;
  @override
  DateTime? get paidDate;
  @override
  String? get challanNo;
  @override
  int? get installmentNumber;
  @override
  String? get feePlanId; // ---- Printed challan details (used by the PDF renderer) -----------------
  @override
  String? get contactNo;
  @override
  String? get guardianCnic;
  @override
  String? get schoolAccountNo;
  @override
  String? get footerNote; // ---- Settlement (audit §5 "Challan lifecycle") --------------------------
  /// Total received against this challan so far. A school counter takes part
  /// payments, so settlement is a running figure, not a boolean.
  @override
  double get amountPaid;

  /// Unpaid balance carried in from an earlier challan. Real schools roll a
  /// shortfall onto the next month's bill rather than leaving two live
  /// challans competing for the same rupees.
  @override
  double get arrears;

  /// Set on the challan whose balance was rolled forward, pointing at the
  /// challan that absorbed it — so the trail is followable in both
  /// directions.
  @override
  String? get carriedToChallanId;

  /// The billing month this challan covers, as `yyyy-MM`. Month-end runs use
  /// it to tell "already issued" from "needs issuing".
  @override
  String? get billingPeriod;

  /// Create a copy of FeeChallan
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$FeeChallanImplCopyWith<_$FeeChallanImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
