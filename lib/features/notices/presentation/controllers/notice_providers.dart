/// Shared notices wiring + controller.
///
/// ── PHASE 1: [noticeRepositoryProvider] returns the in-memory mock.
/// ── PHASE 2: swap to a Supabase-backed impl (with a realtime `watch()`).
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/di/providers.dart';
import '../../../../core/config/app_config.dart';
import '../../data/repositories/mock/in_memory_notice_repository.dart';
import '../../data/repositories/supabase_notice_repository.dart';
import '../../domain/entities/notice.dart';
import '../../domain/repositories/notice_repository.dart';

/// ⟵ PHASE-2 SWAP POINT.
final noticeRepositoryProvider = Provider<NoticeRepository>((ref) {
  if (!AppConfig.isConfigured || !supabaseIsReady) {
    return InMemoryNoticeRepository();
  }
  return SupabaseNoticeRepository(ref.watch(supabaseClientProvider));
});

/// Notices for the current user — one controller shared by every role's screen.
class NoticesController extends AsyncNotifier<List<Notice>> {
  @override
  Future<List<Notice>> build() async {
    final result = await ref.watch(noticeRepositoryProvider).fetchNotices();
    return result.getOrElse((failure) => throw failure);
  }

  Future<void> addNotice({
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
  }) async {
    final result = await ref
        .read(noticeRepositoryProvider)
        .addNotice(
          title: title,
          body: body,
          audience: audience,
          scheduledFor: scheduledFor,
          targetClass: targetClass,
          noticeType: noticeType,
          category: category,
          priority: priority,
          expiresAt: expiresAt,
          attachmentName: attachmentName,
          createdBy: createdBy,
          createdByRole: createdByRole,
          targetSection: targetSection,
          targetStudentId: targetStudentId,
          targetTeacherId: targetTeacherId,
          subject: subject,
          dueDate: dueDate,
        );
    await result.match(
      (f) async => state = AsyncError(f, StackTrace.current),
      (_) async => _reload(),
    );
  }

  Future<void> toggleSaved(String noticeId) async {
    await ref.read(noticeRepositoryProvider).toggleSaved(noticeId);
    await _reload();
  }

  /// Marks a notice read by [userId] and refreshes (Read / Unread views).
  Future<void> markRead(String noticeId, String userId) async {
    await ref
        .read(noticeRepositoryProvider)
        .markRead(noticeId: noticeId, userId: userId);
    await _reload();
  }

  Future<void> _reload() async {
    state = const AsyncLoading();
    final result = await ref.read(noticeRepositoryProvider).fetchNotices();
    state = result.match(
      (f) => AsyncError(f, StackTrace.current),
      AsyncData.new,
    );
  }
}

final noticesControllerProvider =
    AsyncNotifierProvider<NoticesController, List<Notice>>(
      NoticesController.new,
    );
