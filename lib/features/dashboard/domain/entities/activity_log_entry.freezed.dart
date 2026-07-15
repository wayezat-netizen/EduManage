// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'activity_log_entry.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

/// @nodoc
mixin _$ActivityLogEntry {
  String get iconKey => throw _privateConstructorUsedError;
  String get boldPrefix => throw _privateConstructorUsedError;
  String get text => throw _privateConstructorUsedError;
  DateTime get timestamp => throw _privateConstructorUsedError;

  /// Create a copy of ActivityLogEntry
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $ActivityLogEntryCopyWith<ActivityLogEntry> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $ActivityLogEntryCopyWith<$Res> {
  factory $ActivityLogEntryCopyWith(
    ActivityLogEntry value,
    $Res Function(ActivityLogEntry) then,
  ) = _$ActivityLogEntryCopyWithImpl<$Res, ActivityLogEntry>;
  @useResult
  $Res call({
    String iconKey,
    String boldPrefix,
    String text,
    DateTime timestamp,
  });
}

/// @nodoc
class _$ActivityLogEntryCopyWithImpl<$Res, $Val extends ActivityLogEntry>
    implements $ActivityLogEntryCopyWith<$Res> {
  _$ActivityLogEntryCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of ActivityLogEntry
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? iconKey = null,
    Object? boldPrefix = null,
    Object? text = null,
    Object? timestamp = null,
  }) {
    return _then(
      _value.copyWith(
            iconKey: null == iconKey
                ? _value.iconKey
                : iconKey // ignore: cast_nullable_to_non_nullable
                      as String,
            boldPrefix: null == boldPrefix
                ? _value.boldPrefix
                : boldPrefix // ignore: cast_nullable_to_non_nullable
                      as String,
            text: null == text
                ? _value.text
                : text // ignore: cast_nullable_to_non_nullable
                      as String,
            timestamp: null == timestamp
                ? _value.timestamp
                : timestamp // ignore: cast_nullable_to_non_nullable
                      as DateTime,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$ActivityLogEntryImplCopyWith<$Res>
    implements $ActivityLogEntryCopyWith<$Res> {
  factory _$$ActivityLogEntryImplCopyWith(
    _$ActivityLogEntryImpl value,
    $Res Function(_$ActivityLogEntryImpl) then,
  ) = __$$ActivityLogEntryImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String iconKey,
    String boldPrefix,
    String text,
    DateTime timestamp,
  });
}

/// @nodoc
class __$$ActivityLogEntryImplCopyWithImpl<$Res>
    extends _$ActivityLogEntryCopyWithImpl<$Res, _$ActivityLogEntryImpl>
    implements _$$ActivityLogEntryImplCopyWith<$Res> {
  __$$ActivityLogEntryImplCopyWithImpl(
    _$ActivityLogEntryImpl _value,
    $Res Function(_$ActivityLogEntryImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of ActivityLogEntry
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? iconKey = null,
    Object? boldPrefix = null,
    Object? text = null,
    Object? timestamp = null,
  }) {
    return _then(
      _$ActivityLogEntryImpl(
        iconKey: null == iconKey
            ? _value.iconKey
            : iconKey // ignore: cast_nullable_to_non_nullable
                  as String,
        boldPrefix: null == boldPrefix
            ? _value.boldPrefix
            : boldPrefix // ignore: cast_nullable_to_non_nullable
                  as String,
        text: null == text
            ? _value.text
            : text // ignore: cast_nullable_to_non_nullable
                  as String,
        timestamp: null == timestamp
            ? _value.timestamp
            : timestamp // ignore: cast_nullable_to_non_nullable
                  as DateTime,
      ),
    );
  }
}

/// @nodoc

class _$ActivityLogEntryImpl implements _ActivityLogEntry {
  const _$ActivityLogEntryImpl({
    required this.iconKey,
    required this.boldPrefix,
    required this.text,
    required this.timestamp,
  });

  @override
  final String iconKey;
  @override
  final String boldPrefix;
  @override
  final String text;
  @override
  final DateTime timestamp;

  @override
  String toString() {
    return 'ActivityLogEntry(iconKey: $iconKey, boldPrefix: $boldPrefix, text: $text, timestamp: $timestamp)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$ActivityLogEntryImpl &&
            (identical(other.iconKey, iconKey) || other.iconKey == iconKey) &&
            (identical(other.boldPrefix, boldPrefix) ||
                other.boldPrefix == boldPrefix) &&
            (identical(other.text, text) || other.text == text) &&
            (identical(other.timestamp, timestamp) ||
                other.timestamp == timestamp));
  }

  @override
  int get hashCode =>
      Object.hash(runtimeType, iconKey, boldPrefix, text, timestamp);

  /// Create a copy of ActivityLogEntry
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$ActivityLogEntryImplCopyWith<_$ActivityLogEntryImpl> get copyWith =>
      __$$ActivityLogEntryImplCopyWithImpl<_$ActivityLogEntryImpl>(
        this,
        _$identity,
      );
}

abstract class _ActivityLogEntry implements ActivityLogEntry {
  const factory _ActivityLogEntry({
    required final String iconKey,
    required final String boldPrefix,
    required final String text,
    required final DateTime timestamp,
  }) = _$ActivityLogEntryImpl;

  @override
  String get iconKey;
  @override
  String get boldPrefix;
  @override
  String get text;
  @override
  DateTime get timestamp;

  /// Create a copy of ActivityLogEntry
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$ActivityLogEntryImplCopyWith<_$ActivityLogEntryImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
