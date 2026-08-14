// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'fee_payment.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

/// @nodoc
mixin _$FeePayment {
  String get id => throw _privateConstructorUsedError;
  String get schoolId => throw _privateConstructorUsedError;
  String get challanId => throw _privateConstructorUsedError;
  String get studentId => throw _privateConstructorUsedError;
  String get studentName => throw _privateConstructorUsedError;
  String get className => throw _privateConstructorUsedError;

  /// Amount received in this transaction (never the challan total).
  double get amount => throw _privateConstructorUsedError;
  DateTime get paidDate => throw _privateConstructorUsedError;

  /// One of [PaymentMethod].
  String get method => throw _privateConstructorUsedError;

  /// Human-readable receipt number handed to the payer.
  String get receiptNo => throw _privateConstructorUsedError;

  /// Free text — cheque number, depositor name, "paid by uncle", etc.
  String? get note => throw _privateConstructorUsedError;

  /// Payment proof screenshot URL / base64 / path
  String? get proofImageUrl => throw _privateConstructorUsedError;

  /// Verification status: 'pending', 'verified', 'rejected'
  String get verificationStatus => throw _privateConstructorUsedError;
  String? get verifiedBy => throw _privateConstructorUsedError;
  DateTime? get verifiedAt => throw _privateConstructorUsedError;
  String? get rejectionReason => throw _privateConstructorUsedError;

  /// The challan's outstanding balance immediately after this payment, so a
  /// reprinted receipt still shows what it showed on the day.
  double get balanceAfter => throw _privateConstructorUsedError;

  /// Create a copy of FeePayment
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $FeePaymentCopyWith<FeePayment> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $FeePaymentCopyWith<$Res> {
  factory $FeePaymentCopyWith(
    FeePayment value,
    $Res Function(FeePayment) then,
  ) = _$FeePaymentCopyWithImpl<$Res, FeePayment>;
  @useResult
  $Res call({
    String id,
    String schoolId,
    String challanId,
    String studentId,
    String studentName,
    String className,
    double amount,
    DateTime paidDate,
    String method,
    String receiptNo,
    String? note,
    String? proofImageUrl,
    String verificationStatus,
    String? verifiedBy,
    DateTime? verifiedAt,
    String? rejectionReason,
    double balanceAfter,
  });
}

/// @nodoc
class _$FeePaymentCopyWithImpl<$Res, $Val extends FeePayment>
    implements $FeePaymentCopyWith<$Res> {
  _$FeePaymentCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of FeePayment
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? schoolId = null,
    Object? challanId = null,
    Object? studentId = null,
    Object? studentName = null,
    Object? className = null,
    Object? amount = null,
    Object? paidDate = null,
    Object? method = null,
    Object? receiptNo = null,
    Object? note = freezed,
    Object? proofImageUrl = freezed,
    Object? verificationStatus = null,
    Object? verifiedBy = freezed,
    Object? verifiedAt = freezed,
    Object? rejectionReason = freezed,
    Object? balanceAfter = null,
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
            challanId: null == challanId
                ? _value.challanId
                : challanId // ignore: cast_nullable_to_non_nullable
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
            amount: null == amount
                ? _value.amount
                : amount // ignore: cast_nullable_to_non_nullable
                      as double,
            paidDate: null == paidDate
                ? _value.paidDate
                : paidDate // ignore: cast_nullable_to_non_nullable
                      as DateTime,
            method: null == method
                ? _value.method
                : method // ignore: cast_nullable_to_non_nullable
                      as String,
            receiptNo: null == receiptNo
                ? _value.receiptNo
                : receiptNo // ignore: cast_nullable_to_non_nullable
                      as String,
            note: freezed == note
                ? _value.note
                : note // ignore: cast_nullable_to_non_nullable
                      as String?,
            proofImageUrl: freezed == proofImageUrl
                ? _value.proofImageUrl
                : proofImageUrl // ignore: cast_nullable_to_non_nullable
                      as String?,
            verificationStatus: null == verificationStatus
                ? _value.verificationStatus
                : verificationStatus // ignore: cast_nullable_to_non_nullable
                      as String,
            verifiedBy: freezed == verifiedBy
                ? _value.verifiedBy
                : verifiedBy // ignore: cast_nullable_to_non_nullable
                      as String?,
            verifiedAt: freezed == verifiedAt
                ? _value.verifiedAt
                : verifiedAt // ignore: cast_nullable_to_non_nullable
                      as DateTime?,
            rejectionReason: freezed == rejectionReason
                ? _value.rejectionReason
                : rejectionReason // ignore: cast_nullable_to_non_nullable
                      as String?,
            balanceAfter: null == balanceAfter
                ? _value.balanceAfter
                : balanceAfter // ignore: cast_nullable_to_non_nullable
                      as double,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$FeePaymentImplCopyWith<$Res>
    implements $FeePaymentCopyWith<$Res> {
  factory _$$FeePaymentImplCopyWith(
    _$FeePaymentImpl value,
    $Res Function(_$FeePaymentImpl) then,
  ) = __$$FeePaymentImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String id,
    String schoolId,
    String challanId,
    String studentId,
    String studentName,
    String className,
    double amount,
    DateTime paidDate,
    String method,
    String receiptNo,
    String? note,
    String? proofImageUrl,
    String verificationStatus,
    String? verifiedBy,
    DateTime? verifiedAt,
    String? rejectionReason,
    double balanceAfter,
  });
}

/// @nodoc
class __$$FeePaymentImplCopyWithImpl<$Res>
    extends _$FeePaymentCopyWithImpl<$Res, _$FeePaymentImpl>
    implements _$$FeePaymentImplCopyWith<$Res> {
  __$$FeePaymentImplCopyWithImpl(
    _$FeePaymentImpl _value,
    $Res Function(_$FeePaymentImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of FeePayment
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? schoolId = null,
    Object? challanId = null,
    Object? studentId = null,
    Object? studentName = null,
    Object? className = null,
    Object? amount = null,
    Object? paidDate = null,
    Object? method = null,
    Object? receiptNo = null,
    Object? note = freezed,
    Object? proofImageUrl = freezed,
    Object? verificationStatus = null,
    Object? verifiedBy = freezed,
    Object? verifiedAt = freezed,
    Object? rejectionReason = freezed,
    Object? balanceAfter = null,
  }) {
    return _then(
      _$FeePaymentImpl(
        id: null == id
            ? _value.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String,
        schoolId: null == schoolId
            ? _value.schoolId
            : schoolId // ignore: cast_nullable_to_non_nullable
                  as String,
        challanId: null == challanId
            ? _value.challanId
            : challanId // ignore: cast_nullable_to_non_nullable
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
        amount: null == amount
            ? _value.amount
            : amount // ignore: cast_nullable_to_non_nullable
                  as double,
        paidDate: null == paidDate
            ? _value.paidDate
            : paidDate // ignore: cast_nullable_to_non_nullable
                  as DateTime,
        method: null == method
            ? _value.method
            : method // ignore: cast_nullable_to_non_nullable
                  as String,
        receiptNo: null == receiptNo
            ? _value.receiptNo
            : receiptNo // ignore: cast_nullable_to_non_nullable
                  as String,
        note: freezed == note
            ? _value.note
            : note // ignore: cast_nullable_to_non_nullable
                  as String?,
        proofImageUrl: freezed == proofImageUrl
            ? _value.proofImageUrl
            : proofImageUrl // ignore: cast_nullable_to_non_nullable
                  as String?,
        verificationStatus: null == verificationStatus
            ? _value.verificationStatus
            : verificationStatus // ignore: cast_nullable_to_non_nullable
                  as String,
        verifiedBy: freezed == verifiedBy
            ? _value.verifiedBy
            : verifiedBy // ignore: cast_nullable_to_non_nullable
                  as String?,
        verifiedAt: freezed == verifiedAt
            ? _value.verifiedAt
            : verifiedAt // ignore: cast_nullable_to_non_nullable
                  as DateTime?,
        rejectionReason: freezed == rejectionReason
            ? _value.rejectionReason
            : rejectionReason // ignore: cast_nullable_to_non_nullable
                  as String?,
        balanceAfter: null == balanceAfter
            ? _value.balanceAfter
            : balanceAfter // ignore: cast_nullable_to_non_nullable
                  as double,
      ),
    );
  }
}

/// @nodoc

class _$FeePaymentImpl extends _FeePayment {
  const _$FeePaymentImpl({
    required this.id,
    required this.schoolId,
    required this.challanId,
    required this.studentId,
    required this.studentName,
    required this.className,
    required this.amount,
    required this.paidDate,
    required this.method,
    required this.receiptNo,
    this.note,
    this.proofImageUrl,
    this.verificationStatus = 'verified',
    this.verifiedBy,
    this.verifiedAt,
    this.rejectionReason,
    this.balanceAfter = 0,
  }) : super._();

  @override
  final String id;
  @override
  final String schoolId;
  @override
  final String challanId;
  @override
  final String studentId;
  @override
  final String studentName;
  @override
  final String className;

  /// Amount received in this transaction (never the challan total).
  @override
  final double amount;
  @override
  final DateTime paidDate;

  /// One of [PaymentMethod].
  @override
  final String method;

  /// Human-readable receipt number handed to the payer.
  @override
  final String receiptNo;

  /// Free text — cheque number, depositor name, "paid by uncle", etc.
  @override
  final String? note;

  /// Payment proof screenshot URL / base64 / path
  @override
  final String? proofImageUrl;

  /// Verification status: 'pending', 'verified', 'rejected'
  @override
  @JsonKey()
  final String verificationStatus;
  @override
  final String? verifiedBy;
  @override
  final DateTime? verifiedAt;
  @override
  final String? rejectionReason;

  /// The challan's outstanding balance immediately after this payment, so a
  /// reprinted receipt still shows what it showed on the day.
  @override
  @JsonKey()
  final double balanceAfter;

  @override
  String toString() {
    return 'FeePayment(id: $id, schoolId: $schoolId, challanId: $challanId, studentId: $studentId, studentName: $studentName, className: $className, amount: $amount, paidDate: $paidDate, method: $method, receiptNo: $receiptNo, note: $note, proofImageUrl: $proofImageUrl, verificationStatus: $verificationStatus, verifiedBy: $verifiedBy, verifiedAt: $verifiedAt, rejectionReason: $rejectionReason, balanceAfter: $balanceAfter)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$FeePaymentImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.schoolId, schoolId) ||
                other.schoolId == schoolId) &&
            (identical(other.challanId, challanId) ||
                other.challanId == challanId) &&
            (identical(other.studentId, studentId) ||
                other.studentId == studentId) &&
            (identical(other.studentName, studentName) ||
                other.studentName == studentName) &&
            (identical(other.className, className) ||
                other.className == className) &&
            (identical(other.amount, amount) || other.amount == amount) &&
            (identical(other.paidDate, paidDate) ||
                other.paidDate == paidDate) &&
            (identical(other.method, method) || other.method == method) &&
            (identical(other.receiptNo, receiptNo) ||
                other.receiptNo == receiptNo) &&
            (identical(other.note, note) || other.note == note) &&
            (identical(other.proofImageUrl, proofImageUrl) ||
                other.proofImageUrl == proofImageUrl) &&
            (identical(other.verificationStatus, verificationStatus) ||
                other.verificationStatus == verificationStatus) &&
            (identical(other.verifiedBy, verifiedBy) ||
                other.verifiedBy == verifiedBy) &&
            (identical(other.verifiedAt, verifiedAt) ||
                other.verifiedAt == verifiedAt) &&
            (identical(other.rejectionReason, rejectionReason) ||
                other.rejectionReason == rejectionReason) &&
            (identical(other.balanceAfter, balanceAfter) ||
                other.balanceAfter == balanceAfter));
  }

  @override
  int get hashCode => Object.hash(
    runtimeType,
    id,
    schoolId,
    challanId,
    studentId,
    studentName,
    className,
    amount,
    paidDate,
    method,
    receiptNo,
    note,
    proofImageUrl,
    verificationStatus,
    verifiedBy,
    verifiedAt,
    rejectionReason,
    balanceAfter,
  );

  /// Create a copy of FeePayment
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$FeePaymentImplCopyWith<_$FeePaymentImpl> get copyWith =>
      __$$FeePaymentImplCopyWithImpl<_$FeePaymentImpl>(this, _$identity);
}

abstract class _FeePayment extends FeePayment {
  const factory _FeePayment({
    required final String id,
    required final String schoolId,
    required final String challanId,
    required final String studentId,
    required final String studentName,
    required final String className,
    required final double amount,
    required final DateTime paidDate,
    required final String method,
    required final String receiptNo,
    final String? note,
    final String? proofImageUrl,
    final String verificationStatus,
    final String? verifiedBy,
    final DateTime? verifiedAt,
    final String? rejectionReason,
    final double balanceAfter,
  }) = _$FeePaymentImpl;
  const _FeePayment._() : super._();

  @override
  String get id;
  @override
  String get schoolId;
  @override
  String get challanId;
  @override
  String get studentId;
  @override
  String get studentName;
  @override
  String get className;

  /// Amount received in this transaction (never the challan total).
  @override
  double get amount;
  @override
  DateTime get paidDate;

  /// One of [PaymentMethod].
  @override
  String get method;

  /// Human-readable receipt number handed to the payer.
  @override
  String get receiptNo;

  /// Free text — cheque number, depositor name, "paid by uncle", etc.
  @override
  String? get note;

  /// Payment proof screenshot URL / base64 / path
  @override
  String? get proofImageUrl;

  /// Verification status: 'pending', 'verified', 'rejected'
  @override
  String get verificationStatus;
  @override
  String? get verifiedBy;
  @override
  DateTime? get verifiedAt;
  @override
  String? get rejectionReason;

  /// The challan's outstanding balance immediately after this payment, so a
  /// reprinted receipt still shows what it showed on the day.
  @override
  double get balanceAfter;

  /// Create a copy of FeePayment
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$FeePaymentImplCopyWith<_$FeePaymentImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
