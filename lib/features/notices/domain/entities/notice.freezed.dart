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
  String? get targetClass =>
      throw _privateConstructorUsedError; // ── Enhanced role-based notice fields ────────────────────────────────────
  // Every field below is optional / defaulted, so all existing Notice(...)
  // construction, copyWith and repository calls keep compiling unchanged.
  /// Kind of notice: notice | homework | assignment | exam | test | reminder
  /// | announcement. Drives the student "sections" and the badge glyph.
  String get noticeType => throw _privateConstructorUsedError;

  /// Free-text category label (General, Exam, Fee, Event, Sports …).
  String? get category => throw _privateConstructorUsedError;

  /// low | normal | high | urgent — shown as a coloured priority badge.
  String get priority => throw _privateConstructorUsedError;

  /// When the notice stops being relevant. Null = never expires.
  DateTime? get expiresAt => throw _privateConstructorUsedError;

  /// Dummy attachment file name (real upload lands with Supabase later).
  String? get attachmentName => throw _privateConstructorUsedError;

  /// Display name of the author, e.g. "Admin Office" or "Wayez Amir".
  String? get createdBy => throw _privateConstructorUsedError;

  /// admin | teacher — who authored it (drives edit rights + default scope).
  String get createdByRole => throw _privateConstructorUsedError;

  /// Narrower targets. Any non-null value scopes the notice to that entity
  /// (used together with [audience] to resolve who can see it).
  String? get targetSection => throw _privateConstructorUsedError;
  String? get targetStudentId => throw _privateConstructorUsedError;
  String? get targetTeacherId => throw _privateConstructorUsedError;

  /// Teacher-notice academic context (subject the notice belongs to).
  String? get subject => throw _privateConstructorUsedError;

  /// Due date for homework / assignment / test notices.
  DateTime? get dueDate => throw _privateConstructorUsedError;

  /// User ids that have opened this notice — powers read / unread views.
  List<String> get readBy => throw _privateConstructorUsedError;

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
    String noticeType,
    String? category,
    String priority,
    DateTime? expiresAt,
    String? attachmentName,
    String? createdBy,
    String createdByRole,
    String? targetSection,
    String? targetStudentId,
    String? targetTeacherId,
    String? subject,
    DateTime? dueDate,
    List<String> readBy,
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
    Object? noticeType = null,
    Object? category = freezed,
    Object? priority = null,
    Object? expiresAt = freezed,
    Object? attachmentName = freezed,
    Object? createdBy = freezed,
    Object? createdByRole = null,
    Object? targetSection = freezed,
    Object? targetStudentId = freezed,
    Object? targetTeacherId = freezed,
    Object? subject = freezed,
    Object? dueDate = freezed,
    Object? readBy = null,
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
            noticeType: null == noticeType
                ? _value.noticeType
                : noticeType // ignore: cast_nullable_to_non_nullable
                      as String,
            category: freezed == category
                ? _value.category
                : category // ignore: cast_nullable_to_non_nullable
                      as String?,
            priority: null == priority
                ? _value.priority
                : priority // ignore: cast_nullable_to_non_nullable
                      as String,
            expiresAt: freezed == expiresAt
                ? _value.expiresAt
                : expiresAt // ignore: cast_nullable_to_non_nullable
                      as DateTime?,
            attachmentName: freezed == attachmentName
                ? _value.attachmentName
                : attachmentName // ignore: cast_nullable_to_non_nullable
                      as String?,
            createdBy: freezed == createdBy
                ? _value.createdBy
                : createdBy // ignore: cast_nullable_to_non_nullable
                      as String?,
            createdByRole: null == createdByRole
                ? _value.createdByRole
                : createdByRole // ignore: cast_nullable_to_non_nullable
                      as String,
            targetSection: freezed == targetSection
                ? _value.targetSection
                : targetSection // ignore: cast_nullable_to_non_nullable
                      as String?,
            targetStudentId: freezed == targetStudentId
                ? _value.targetStudentId
                : targetStudentId // ignore: cast_nullable_to_non_nullable
                      as String?,
            targetTeacherId: freezed == targetTeacherId
                ? _value.targetTeacherId
                : targetTeacherId // ignore: cast_nullable_to_non_nullable
                      as String?,
            subject: freezed == subject
                ? _value.subject
                : subject // ignore: cast_nullable_to_non_nullable
                      as String?,
            dueDate: freezed == dueDate
                ? _value.dueDate
                : dueDate // ignore: cast_nullable_to_non_nullable
                      as DateTime?,
            readBy: null == readBy
                ? _value.readBy
                : readBy // ignore: cast_nullable_to_non_nullable
                      as List<String>,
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
    String noticeType,
    String? category,
    String priority,
    DateTime? expiresAt,
    String? attachmentName,
    String? createdBy,
    String createdByRole,
    String? targetSection,
    String? targetStudentId,
    String? targetTeacherId,
    String? subject,
    DateTime? dueDate,
    List<String> readBy,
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
    Object? noticeType = null,
    Object? category = freezed,
    Object? priority = null,
    Object? expiresAt = freezed,
    Object? attachmentName = freezed,
    Object? createdBy = freezed,
    Object? createdByRole = null,
    Object? targetSection = freezed,
    Object? targetStudentId = freezed,
    Object? targetTeacherId = freezed,
    Object? subject = freezed,
    Object? dueDate = freezed,
    Object? readBy = null,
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
        noticeType: null == noticeType
            ? _value.noticeType
            : noticeType // ignore: cast_nullable_to_non_nullable
                  as String,
        category: freezed == category
            ? _value.category
            : category // ignore: cast_nullable_to_non_nullable
                  as String?,
        priority: null == priority
            ? _value.priority
            : priority // ignore: cast_nullable_to_non_nullable
                  as String,
        expiresAt: freezed == expiresAt
            ? _value.expiresAt
            : expiresAt // ignore: cast_nullable_to_non_nullable
                  as DateTime?,
        attachmentName: freezed == attachmentName
            ? _value.attachmentName
            : attachmentName // ignore: cast_nullable_to_non_nullable
                  as String?,
        createdBy: freezed == createdBy
            ? _value.createdBy
            : createdBy // ignore: cast_nullable_to_non_nullable
                  as String?,
        createdByRole: null == createdByRole
            ? _value.createdByRole
            : createdByRole // ignore: cast_nullable_to_non_nullable
                  as String,
        targetSection: freezed == targetSection
            ? _value.targetSection
            : targetSection // ignore: cast_nullable_to_non_nullable
                  as String?,
        targetStudentId: freezed == targetStudentId
            ? _value.targetStudentId
            : targetStudentId // ignore: cast_nullable_to_non_nullable
                  as String?,
        targetTeacherId: freezed == targetTeacherId
            ? _value.targetTeacherId
            : targetTeacherId // ignore: cast_nullable_to_non_nullable
                  as String?,
        subject: freezed == subject
            ? _value.subject
            : subject // ignore: cast_nullable_to_non_nullable
                  as String?,
        dueDate: freezed == dueDate
            ? _value.dueDate
            : dueDate // ignore: cast_nullable_to_non_nullable
                  as DateTime?,
        readBy: null == readBy
            ? _value._readBy
            : readBy // ignore: cast_nullable_to_non_nullable
                  as List<String>,
      ),
    );
  }
}

/// @nodoc

class _$NoticeImpl extends _Notice {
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
    this.noticeType = 'notice',
    this.category,
    this.priority = 'normal',
    this.expiresAt,
    this.attachmentName,
    this.createdBy,
    this.createdByRole = 'admin',
    this.targetSection,
    this.targetStudentId,
    this.targetTeacherId,
    this.subject,
    this.dueDate,
    final List<String> readBy = const <String>[],
  }) : _readBy = readBy,
       super._();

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
  // ── Enhanced role-based notice fields ────────────────────────────────────
  // Every field below is optional / defaulted, so all existing Notice(...)
  // construction, copyWith and repository calls keep compiling unchanged.
  /// Kind of notice: notice | homework | assignment | exam | test | reminder
  /// | announcement. Drives the student "sections" and the badge glyph.
  @override
  @JsonKey()
  final String noticeType;

  /// Free-text category label (General, Exam, Fee, Event, Sports …).
  @override
  final String? category;

  /// low | normal | high | urgent — shown as a coloured priority badge.
  @override
  @JsonKey()
  final String priority;

  /// When the notice stops being relevant. Null = never expires.
  @override
  final DateTime? expiresAt;

  /// Dummy attachment file name (real upload lands with Supabase later).
  @override
  final String? attachmentName;

  /// Display name of the author, e.g. "Admin Office" or "Wayez Amir".
  @override
  final String? createdBy;

  /// admin | teacher — who authored it (drives edit rights + default scope).
  @override
  @JsonKey()
  final String createdByRole;

  /// Narrower targets. Any non-null value scopes the notice to that entity
  /// (used together with [audience] to resolve who can see it).
  @override
  final String? targetSection;
  @override
  final String? targetStudentId;
  @override
  final String? targetTeacherId;

  /// Teacher-notice academic context (subject the notice belongs to).
  @override
  final String? subject;

  /// Due date for homework / assignment / test notices.
  @override
  final DateTime? dueDate;

  /// User ids that have opened this notice — powers read / unread views.
  final List<String> _readBy;

  /// User ids that have opened this notice — powers read / unread views.
  @override
  @JsonKey()
  List<String> get readBy {
    if (_readBy is EqualUnmodifiableListView) return _readBy;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_readBy);
  }

  @override
  String toString() {
    return 'Notice(id: $id, schoolId: $schoolId, title: $title, body: $body, publishedAt: $publishedAt, pinned: $pinned, audience: $audience, saved: $saved, scheduledFor: $scheduledFor, targetClass: $targetClass, noticeType: $noticeType, category: $category, priority: $priority, expiresAt: $expiresAt, attachmentName: $attachmentName, createdBy: $createdBy, createdByRole: $createdByRole, targetSection: $targetSection, targetStudentId: $targetStudentId, targetTeacherId: $targetTeacherId, subject: $subject, dueDate: $dueDate, readBy: $readBy)';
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
                other.targetClass == targetClass) &&
            (identical(other.noticeType, noticeType) ||
                other.noticeType == noticeType) &&
            (identical(other.category, category) ||
                other.category == category) &&
            (identical(other.priority, priority) ||
                other.priority == priority) &&
            (identical(other.expiresAt, expiresAt) ||
                other.expiresAt == expiresAt) &&
            (identical(other.attachmentName, attachmentName) ||
                other.attachmentName == attachmentName) &&
            (identical(other.createdBy, createdBy) ||
                other.createdBy == createdBy) &&
            (identical(other.createdByRole, createdByRole) ||
                other.createdByRole == createdByRole) &&
            (identical(other.targetSection, targetSection) ||
                other.targetSection == targetSection) &&
            (identical(other.targetStudentId, targetStudentId) ||
                other.targetStudentId == targetStudentId) &&
            (identical(other.targetTeacherId, targetTeacherId) ||
                other.targetTeacherId == targetTeacherId) &&
            (identical(other.subject, subject) || other.subject == subject) &&
            (identical(other.dueDate, dueDate) || other.dueDate == dueDate) &&
            const DeepCollectionEquality().equals(other._readBy, _readBy));
  }

  @override
  int get hashCode => Object.hashAll([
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
    noticeType,
    category,
    priority,
    expiresAt,
    attachmentName,
    createdBy,
    createdByRole,
    targetSection,
    targetStudentId,
    targetTeacherId,
    subject,
    dueDate,
    const DeepCollectionEquality().hash(_readBy),
  ]);

  /// Create a copy of Notice
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$NoticeImplCopyWith<_$NoticeImpl> get copyWith =>
      __$$NoticeImplCopyWithImpl<_$NoticeImpl>(this, _$identity);
}

abstract class _Notice extends Notice {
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
    final String noticeType,
    final String? category,
    final String priority,
    final DateTime? expiresAt,
    final String? attachmentName,
    final String? createdBy,
    final String createdByRole,
    final String? targetSection,
    final String? targetStudentId,
    final String? targetTeacherId,
    final String? subject,
    final DateTime? dueDate,
    final List<String> readBy,
  }) = _$NoticeImpl;
  const _Notice._() : super._();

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
  String? get targetClass; // ── Enhanced role-based notice fields ────────────────────────────────────
  // Every field below is optional / defaulted, so all existing Notice(...)
  // construction, copyWith and repository calls keep compiling unchanged.
  /// Kind of notice: notice | homework | assignment | exam | test | reminder
  /// | announcement. Drives the student "sections" and the badge glyph.
  @override
  String get noticeType;

  /// Free-text category label (General, Exam, Fee, Event, Sports …).
  @override
  String? get category;

  /// low | normal | high | urgent — shown as a coloured priority badge.
  @override
  String get priority;

  /// When the notice stops being relevant. Null = never expires.
  @override
  DateTime? get expiresAt;

  /// Dummy attachment file name (real upload lands with Supabase later).
  @override
  String? get attachmentName;

  /// Display name of the author, e.g. "Admin Office" or "Wayez Amir".
  @override
  String? get createdBy;

  /// admin | teacher — who authored it (drives edit rights + default scope).
  @override
  String get createdByRole;

  /// Narrower targets. Any non-null value scopes the notice to that entity
  /// (used together with [audience] to resolve who can see it).
  @override
  String? get targetSection;
  @override
  String? get targetStudentId;
  @override
  String? get targetTeacherId;

  /// Teacher-notice academic context (subject the notice belongs to).
  @override
  String? get subject;

  /// Due date for homework / assignment / test notices.
  @override
  DateTime? get dueDate;

  /// User ids that have opened this notice — powers read / unread views.
  @override
  List<String> get readBy;

  /// Create a copy of Notice
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$NoticeImplCopyWith<_$NoticeImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
