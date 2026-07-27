/// Shared repository interface (domain) for notices. Consumed by every role's
/// Notices screen and dashboards. Presentation depends on this abstraction.
library;

import 'package:fpdart/fpdart.dart';

import '../../../../core/error/failure.dart';
import '../entities/notice.dart';

abstract class NoticeRepository {
  /// Notices visible to the current user (RLS-scoped to the school + audience).
  Future<Either<Failure, List<Notice>>> fetchNotices();

  /// Post a new notice (audit §7 "Add Notice"). [targetClass] targets a single
  /// class (Student Notice); null broadcasts to the whole [audience].
  ///
  /// Every parameter after [targetClass] is optional with a safe default, so
  /// existing callers keep working; new callers (the enhanced Admin/Teacher
  /// compose forms) pass the richer metadata.
  Future<Either<Failure, Notice>> addNotice({
    required String title,
    required String body,
    required String audience,
    DateTime? scheduledFor,
    String? targetClass,
    String noticeType = 'notice',
    String? category,
    String priority = 'normal',
    DateTime? expiresAt,
    String? attachmentName,
    String? createdBy,
    String createdByRole = 'admin',
    String? targetSection,
    String? targetStudentId,
    String? targetTeacherId,
    String? subject,
    DateTime? dueDate,
  });

  /// Toggle the "Saved Notice" bookmark.
  Future<Either<Failure, Unit>> toggleSaved(String noticeId);

  /// Marks [noticeId] as read by [userId] (powers the Read / Unread views).
  Future<Either<Failure, Unit>> markRead({
    required String noticeId,
    required String userId,
  });
}
