/// Shared notices wiring + controller.
///
/// ── PHASE 1: [noticeRepositoryProvider] returns the in-memory mock.
/// ── PHASE 2: swap to a Supabase-backed impl (with a realtime `watch()`).
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repositories/mock/in_memory_notice_repository.dart';
import '../../domain/entities/notice.dart';
import '../../domain/repositories/notice_repository.dart';

/// ⟵ PHASE-2 SWAP POINT.
final noticeRepositoryProvider = Provider<NoticeRepository>(
  (ref) => InMemoryNoticeRepository(),
);

/// Notices for the current user — one controller shared by every role's screen.
class NoticesController extends AsyncNotifier<List<Notice>> {
  @override
  Future<List<Notice>> build() async {
    final result = await ref.watch(noticeRepositoryProvider).fetchNotices();
    return result.getOrElse((failure) => throw failure);
  }
}

final noticesControllerProvider =
    AsyncNotifierProvider<NoticesController, List<Notice>>(
  NoticesController.new,
);
