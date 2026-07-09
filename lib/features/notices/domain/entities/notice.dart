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
  }) = _Notice;
}
