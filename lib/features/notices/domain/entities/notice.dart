/// Domain entity — a notice/announcement. Shared module: the same [Notice] is
/// rendered for every role via role-aware controllers (build_plan §3 / CLAUDE.md
/// "shared cross-role modules built once"). Pure Dart.
library;

import 'package:freezed_annotation/freezed_annotation.dart';

part 'notice.freezed.dart';

@freezed
class Notice with _$Notice {
  const factory Notice({
    required String id,
    required String schoolId,
    required String title,
    required String body,
    required DateTime publishedAt,
    @Default(false) bool pinned,
    @Default('all') String audience, // all | students | teachers
    /// Bookmarked for the "Saved Notice" view (audit §7).
    @Default(false) bool saved,

    /// Optional publish schedule (audit "Add Notice → Schedule").
    DateTime? scheduledFor,

    /// Targeted class label for Student Notice (audit §7); null = whole audience.
    String? targetClass,

    // ── Enhanced role-based notice fields ────────────────────────────────────
    // Every field below is optional / defaulted, so all existing Notice(...)
    // construction, copyWith and repository calls keep compiling unchanged.
    /// Kind of notice: notice | homework | assignment | exam | test | reminder
    /// | announcement. Drives the student "sections" and the badge glyph.
    @Default('notice') String noticeType,

    /// Free-text category label (General, Exam, Fee, Event, Sports …).
    String? category,

    /// low | normal | high | urgent — shown as a coloured priority badge.
    @Default('normal') String priority,

    /// When the notice stops being relevant. Null = never expires.
    DateTime? expiresAt,

    /// Dummy attachment file name (real upload lands with Supabase later).
    String? attachmentName,

    /// Display name of the author, e.g. "Admin Office" or "Wayez Amir".
    String? createdBy,

    /// admin | teacher — who authored it (drives edit rights + default scope).
    @Default('admin') String createdByRole,

    /// Narrower targets. Any non-null value scopes the notice to that entity
    /// (used together with [audience] to resolve who can see it).
    String? targetSection,
    String? targetStudentId,
    String? targetTeacherId,

    /// Teacher-notice academic context (subject the notice belongs to).
    String? subject,

    /// Due date for homework / assignment / test notices.
    DateTime? dueDate,

    /// User ids that have opened this notice — powers read / unread views.
    @Default(<String>[]) List<String> readBy,
  }) = _Notice;

  const Notice._();

  /// True once [expiresAt] has passed.
  bool get isExpired =>
      expiresAt != null && expiresAt!.isBefore(DateTime.now());

  /// Whether [userId] has already opened this notice.
  bool isReadBy(String userId) => readBy.contains(userId);

  /// True when this notice's [dueDate] is today (student "Due Today" view).
  bool get isDueToday {
    final d = dueDate;
    if (d == null) return false;
    final now = DateTime.now();
    return d.year == now.year && d.month == now.month && d.day == now.day;
  }

  /// True when a class/section/student/teacher target has been set — i.e. the
  /// notice is scoped narrower than its broad [audience].
  bool get isTargeted =>
      targetClass != null ||
      targetSection != null ||
      targetStudentId != null ||
      targetTeacherId != null;
}
