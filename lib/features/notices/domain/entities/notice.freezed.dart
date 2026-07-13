// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'notice.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

/// @nodoc
mixin _$Notice {
  String get id => throw _privateConstructorUsedError;
  String get schoolId => throw _privateConstructorUsedError;
  String get title => throw _privateConstructorUsedError;
  String get body => throw _privateConstructorUsedError;
  DateTime get publishedAt => throw _privateConstructorUsedError;
  bool get pinned => throw _privateConstructorUsedError;
  String get audience =>
      throw _privateConstructorUsedError; // all | students | teachers
  /// Bookmarked for the "Saved Notice" view (audit §7).
  bool get saved => throw _privateConstructorUsedError;

  /// Optional publish schedule (audit "Add Notice → Schedule").
  DateTime? get scheduledFor => throw _privateConstructorUsedError;

  /// Targeted class label for Student Notice (audit §7); null = whole audience.
  String? get targetClass => throw _privateConstructorUsedError;

  /// Create a copy of Notice
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $NoticeCopyWith<Notice> get copyWith => throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $NoticeCopyWith<$Res> {
  factory $NoticeCopyWith(Notice value, $Res Function(Notice) then) =
      _$NoticeCopyWithImpl<$Res, Notice>;
  @useResult
  $Res call({
    String id,
    String schoolId,
    String title,
    String body,
    DateTime publishedAt,
    bool pinned,
    String audience,
    bool saved,
    DateTime? scheduledFor,
    String? targetClass,
  });
}

/// @nodoc
class _$NoticeCopyWithImpl<$Res, $Val extends Notice>
    implements $NoticeCopyWith<$Res> {
  _$NoticeCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of Notice
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? schoolId = null,
    Object? title = null,
    Object? body = null,
    Object? publishedAt = null,
    Object? pinned = null,
    Object? audience = null,
    Object? saved = null,
    Object? scheduledFor = freezed,
    Object? targetClass = freezed,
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
            title: null == title
                ? _value.title
                : title // ignore: cast_nullable_to_non_nullable
                      as String,
            body: null == body
                ? _value.body
                : body // ignore: cast_nullable_to_non_nullable
                      as String,
            publishedAt: null == publishedAt
                ? _value.publishedAt
                : publishedAt // ignore: cast_nullable_to_non_nullable
                      as DateTime,
            pinned: null == pinned
                ? _value.pinned
                : pinned // ignore: cast_nullable_to_non_nullable
                      as bool,
            audience: null == audience
                ? _value.audience
                : audience // ignore: cast_nullable_to_non_nullable
                      as String,
            saved: null == saved
                ? _value.saved
                : saved // ignore: cast_nullable_to_non_nullable
                      as bool,
            scheduledFor: freezed == scheduledFor
                ? _value.scheduledFor
                : scheduledFor // ignore: cast_nullable_to_non_nullable
                      as DateTime?,
            targetClass: freezed == targetClass
                ? _value.targetClass
                : targetClass // ignore: cast_nullable_to_non_nullable
                      as String?,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$NoticeImplCopyWith<$Res> implements $NoticeCopyWith<$Res> {
  factory _$$NoticeImplCopyWith(
    _$NoticeImpl value,
    $Res Function(_$NoticeImpl) then,
  ) = __$$NoticeImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String id,
    String schoolId,
    String title,
    String body,
    DateTime publishedAt,
    bool pinned,
    String audience,
    bool saved,
    DateTime? scheduledFor,
    String? targetClass,
  });
}

/// @nodoc
class __$$NoticeImplCopyWithImpl<$Res>
    extends _$NoticeCopyWithImpl<$Res, _$NoticeImpl>
    implements _$$NoticeImplCopyWith<$Res> {
  __$$NoticeImplCopyWithImpl(
    _$NoticeImpl _value,
    $Res Function(_$NoticeImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of Notice
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? schoolId = null,
    Object? title = null,
    Object? body = null,
    Object? publishedAt = null,
    Object? pinned = null,
    Object? audience = null,
    Object? saved = null,
    Object? scheduledFor = freezed,
    Object? targetClass = freezed,
  }) {
    return _then(
      _$NoticeImpl(
        id: null == id
            ? _value.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String,
        schoolId: null == schoolId
            ? _value.schoolId
            : schoolId // ignore: cast_nullable_to_non_nullable
                  as String,
        title: null == title
            ? _value.title
            : title // ignore: cast_nullable_to_non_nullable
                  as String,
        body: null == body
            ? _value.body
            : body // ignore: cast_nullable_to_non_nullable
                  as String,
        publishedAt: null == publishedAt
            ? _value.publishedAt
            : publishedAt // ignore: cast_nullable_to_non_nullable
                  as DateTime,
        pinned: null == pinned
            ? _value.pinned
            : pinned // ignore: cast_nullable_to_non_nullable
                  as bool,
        audience: null == audience
            ? _value.audience
            : audience // ignore: cast_nullable_to_non_nullable
                  as String,
        saved: null == saved
            ? _value.saved
            : saved // ignore: cast_nullable_to_non_nullable
                  as bool,
        scheduledFor: freezed == scheduledFor
            ? _value.scheduledFor
            : scheduledFor // ignore: cast_nullable_to_non_nullable
                  as DateTime?,
        targetClass: freezed == targetClass
            ? _value.targetClass
            : targetClass // ignore: cast_nullable_to_non_nullable
                  as String?,
      ),
    );
  }
}

/// @nodoc

class _$NoticeImpl implements _Notice {
  const _$NoticeImpl({
    required this.id,
    required this.schoolId,
    required this.title,
    required this.body,
    required this.publishedAt,
    this.pinned = false,
    this.audience = 'all',
    this.saved = false,
    this.scheduledFor,
    this.targetClass,
  });

  @override
  final String id;
  @override
  final String schoolId;
  @override
  final String title;
  @override
  final String body;
  @override
  final DateTime publishedAt;
  @override
  @JsonKey()
  final bool pinned;
  @override
  @JsonKey()
  final String audience;
  // all | students | teachers
  /// Bookmarked for the "Saved Notice" view (audit §7).
  @override
  @JsonKey()
  final bool saved;

  /// Optional publish schedule (audit "Add Notice → Schedule").
  @override
  final DateTime? scheduledFor;

  /// Targeted class label for Student Notice (audit §7); null = whole audience.
  @override
  final String? targetClass;

  @override
  String toString() {
    return 'Notice(id: $id, schoolId: $schoolId, title: $title, body: $body, publishedAt: $publishedAt, pinned: $pinned, audience: $audience, saved: $saved, scheduledFor: $scheduledFor, targetClass: $targetClass)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$NoticeImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.schoolId, schoolId) ||
                other.schoolId == schoolId) &&
            (identical(other.title, title) || other.title == title) &&
            (identical(other.body, body) || other.body == body) &&
            (identical(other.publishedAt, publishedAt) ||
                other.publishedAt == publishedAt) &&
            (identical(other.pinned, pinned) || other.pinned == pinned) &&
            (identical(other.audience, audience) ||
                other.audience == audience) &&
            (identical(other.saved, saved) || other.saved == saved) &&
            (identical(other.scheduledFor, scheduledFor) ||
                other.scheduledFor == scheduledFor) &&
            (identical(other.targetClass, targetClass) ||
                other.targetClass == targetClass));
  }

  @override
  int get hashCode => Object.hash(
    runtimeType,
    id,
    schoolId,
    title,
    body,
    publishedAt,
    pinned,
    audience,
    saved,
    scheduledFor,
    targetClass,
  );

  /// Create a copy of Notice
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$NoticeImplCopyWith<_$NoticeImpl> get copyWith =>
      __$$NoticeImplCopyWithImpl<_$NoticeImpl>(this, _$identity);
}

abstract class _Notice implements Notice {
  const factory _Notice({
    required final String id,
    required final String schoolId,
    required final String title,
    required final String body,
    required final DateTime publishedAt,
    final bool pinned,
    final String audience,
    final bool saved,
    final DateTime? scheduledFor,
    final String? targetClass,
  }) = _$NoticeImpl;

  @override
  String get id;
  @override
  String get schoolId;
  @override
  String get title;
  @override
  String get body;
  @override
  DateTime get publishedAt;
  @override
  bool get pinned;
  @override
  String get audience; // all | students | teachers
  /// Bookmarked for the "Saved Notice" view (audit §7).
  @override
  bool get saved;

  /// Optional publish schedule (audit "Add Notice → Schedule").
  @override
  DateTime? get scheduledFor;

  /// Targeted class label for Student Notice (audit §7); null = whole audience.
  @override
  String? get targetClass;

  /// Create a copy of Notice
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$NoticeImplCopyWith<_$NoticeImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
