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
  Future<Either<Failure, Notice>> addNotice({
    required String title,
    required String body,
    required String audience,
    DateTime? scheduledFor,
    String? targetClass,
  });

  /// Toggle the "Saved Notice" bookmark.
  Future<Either<Failure, Unit>> toggleSaved(String noticeId);
}
