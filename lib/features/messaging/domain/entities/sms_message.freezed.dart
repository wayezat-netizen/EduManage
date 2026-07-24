// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'sms_message.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

/// @nodoc
mixin _$SmsMessage {
  String get id => throw _privateConstructorUsedError;
  String get recipientGroup => throw _privateConstructorUsedError;
  String? get category => throw _privateConstructorUsedError;
  String get message => throw _privateConstructorUsedError;
  int get recipientCount => throw _privateConstructorUsedError;
  DateTime get sentAt => throw _privateConstructorUsedError;
  String? get targetDescription => throw _privateConstructorUsedError;

  /// Create a copy of SmsMessage
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $SmsMessageCopyWith<SmsMessage> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $SmsMessageCopyWith<$Res> {
  factory $SmsMessageCopyWith(
    SmsMessage value,
    $Res Function(SmsMessage) then,
  ) = _$SmsMessageCopyWithImpl<$Res, SmsMessage>;
  @useResult
  $Res call({
    String id,
    String recipientGroup,
    String? category,
    String message,
    int recipientCount,
    DateTime sentAt,
    String? targetDescription,
  });
}

/// @nodoc
class _$SmsMessageCopyWithImpl<$Res, $Val extends SmsMessage>
    implements $SmsMessageCopyWith<$Res> {
  _$SmsMessageCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of SmsMessage
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? recipientGroup = null,
    Object? category = freezed,
    Object? message = null,
    Object? recipientCount = null,
    Object? sentAt = null,
    Object? targetDescription = freezed,
  }) {
    return _then(
      _value.copyWith(
            id: null == id
                ? _value.id
                : id // ignore: cast_nullable_to_non_nullable
                      as String,
            recipientGroup: null == recipientGroup
                ? _value.recipientGroup
                : recipientGroup // ignore: cast_nullable_to_non_nullable
                      as String,
            category: freezed == category
                ? _value.category
                : category // ignore: cast_nullable_to_non_nullable
                      as String?,
            message: null == message
                ? _value.message
                : message // ignore: cast_nullable_to_non_nullable
                      as String,
            recipientCount: null == recipientCount
                ? _value.recipientCount
                : recipientCount // ignore: cast_nullable_to_non_nullable
                      as int,
            sentAt: null == sentAt
                ? _value.sentAt
                : sentAt // ignore: cast_nullable_to_non_nullable
                      as DateTime,
            targetDescription: freezed == targetDescription
                ? _value.targetDescription
                : targetDescription // ignore: cast_nullable_to_non_nullable
                      as String?,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$SmsMessageImplCopyWith<$Res>
    implements $SmsMessageCopyWith<$Res> {
  factory _$$SmsMessageImplCopyWith(
    _$SmsMessageImpl value,
    $Res Function(_$SmsMessageImpl) then,
  ) = __$$SmsMessageImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String id,
    String recipientGroup,
    String? category,
    String message,
    int recipientCount,
    DateTime sentAt,
    String? targetDescription,
  });
}

/// @nodoc
class __$$SmsMessageImplCopyWithImpl<$Res>
    extends _$SmsMessageCopyWithImpl<$Res, _$SmsMessageImpl>
    implements _$$SmsMessageImplCopyWith<$Res> {
  __$$SmsMessageImplCopyWithImpl(
    _$SmsMessageImpl _value,
    $Res Function(_$SmsMessageImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of SmsMessage
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? recipientGroup = null,
    Object? category = freezed,
    Object? message = null,
    Object? recipientCount = null,
    Object? sentAt = null,
    Object? targetDescription = freezed,
  }) {
    return _then(
      _$SmsMessageImpl(
        id: null == id
            ? _value.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String,
        recipientGroup: null == recipientGroup
            ? _value.recipientGroup
            : recipientGroup // ignore: cast_nullable_to_non_nullable
                  as String,
        category: freezed == category
            ? _value.category
            : category // ignore: cast_nullable_to_non_nullable
                  as String?,
        message: null == message
            ? _value.message
            : message // ignore: cast_nullable_to_non_nullable
                  as String,
        recipientCount: null == recipientCount
            ? _value.recipientCount
            : recipientCount // ignore: cast_nullable_to_non_nullable
                  as int,
        sentAt: null == sentAt
            ? _value.sentAt
            : sentAt // ignore: cast_nullable_to_non_nullable
                  as DateTime,
        targetDescription: freezed == targetDescription
            ? _value.targetDescription
            : targetDescription // ignore: cast_nullable_to_non_nullable
                  as String?,
      ),
    );
  }
}

/// @nodoc

class _$SmsMessageImpl implements _SmsMessage {
  const _$SmsMessageImpl({
    required this.id,
    required this.recipientGroup,
    this.category,
    required this.message,
    required this.recipientCount,
    required this.sentAt,
    this.targetDescription,
  });

  @override
  final String id;
  @override
  final String recipientGroup;
  @override
  final String? category;
  @override
  final String message;
  @override
  final int recipientCount;
  @override
  final DateTime sentAt;
  @override
  final String? targetDescription;

  @override
  String toString() {
    return 'SmsMessage(id: $id, recipientGroup: $recipientGroup, category: $category, message: $message, recipientCount: $recipientCount, sentAt: $sentAt, targetDescription: $targetDescription)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$SmsMessageImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.recipientGroup, recipientGroup) ||
                other.recipientGroup == recipientGroup) &&
            (identical(other.category, category) ||
                other.category == category) &&
            (identical(other.message, message) || other.message == message) &&
            (identical(other.recipientCount, recipientCount) ||
                other.recipientCount == recipientCount) &&
            (identical(other.sentAt, sentAt) || other.sentAt == sentAt) &&
            (identical(other.targetDescription, targetDescription) ||
                other.targetDescription == targetDescription));
  }

  @override
  int get hashCode => Object.hash(
    runtimeType,
    id,
    recipientGroup,
    category,
    message,
    recipientCount,
    sentAt,
    targetDescription,
  );

  /// Create a copy of SmsMessage
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$SmsMessageImplCopyWith<_$SmsMessageImpl> get copyWith =>
      __$$SmsMessageImplCopyWithImpl<_$SmsMessageImpl>(this, _$identity);
}

abstract class _SmsMessage implements SmsMessage {
  const factory _SmsMessage({
    required final String id,
    required final String recipientGroup,
    final String? category,
    required final String message,
    required final int recipientCount,
    required final DateTime sentAt,
    final String? targetDescription,
  }) = _$SmsMessageImpl;

  @override
  String get id;
  @override
  String get recipientGroup;
  @override
  String? get category;
  @override
  String get message;
  @override
  int get recipientCount;
  @override
  DateTime get sentAt;
  @override
  String? get targetDescription;

  /// Create a copy of SmsMessage
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$SmsMessageImplCopyWith<_$SmsMessageImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
