/// Shared repository interface (domain) for notices. Consumed by every role's
/// Notices screen and dashboards. Presentation depends on this abstraction.
library;

import 'package:fpdart/fpdart.dart';

import '../../../../core/error/failure.dart';
import '../entities/notice.dart';

abstract class NoticeRepository {
  /// Notices visible to the current user (RLS-scoped to the school + audience).
  Future<Either<Failure, List<Notice>>> fetchNotices();
}
