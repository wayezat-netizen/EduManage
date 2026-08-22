/// Shared notices wiring + controller.
///
/// ── PHASE 1: [noticeRepositoryProvider] returns the in-memory mock.
/// ── PHASE 2: swap to a Supabase-backed impl (with a realtime `watch()`).
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/di/providers.dart';
import '../../../../core/config/app_config.dart';
import '../../../student/presentation/controllers/student_providers.dart';
import '../../../students/domain/entities/student.dart';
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

/// Every notice the signed-in student is allowed to see — the single place the
/// student audience rule lives, so the Notices board and the dashboard's unread
/// count can never disagree about what "my notices" means.
///
/// Scoping is done against the student's real roster row: their id for
/// personally-addressed notices, their class and section for targeted ones.
/// It used to be applied inside the board widget and skipped class/section
/// entirely, so a notice addressed to one class went to the whole school.
final studentVisibleNoticesProvider = FutureProvider<List<Notice>>((ref) async {
  final all = await ref.watch(noticesControllerProvider.future);
  final studentId = ref.watch(currentStudentIdProvider);
  final me = await ref.watch(currentStudentProvider.future);
  return [
    for (final n in all)
      if (isNoticeVisibleToStudent(n, studentId: studentId, student: me)) n,
  ];
});

/// Whether [n] is addressed to this student. Pure, so it is testable and shared
/// by every screen that lists a student's notices.
bool isNoticeVisibleToStudent(
  Notice n, {
  required String studentId,
  required Student? student,
}) {
  if (n.audience == 'teachers') return false;
  if (n.targetTeacherId != null) return false;
  if (n.targetStudentId != null && n.targetStudentId != studentId) return false;
  if (!_matchesTarget(n.targetClass, student?.className, student?.classId)) {
    return false;
  }
  if (!_matchesTarget(n.targetSection, student?.sectionName, student?.sectionId)) {
    return false;
  }
  return true;
}

/// A target label matches when the student's own row carries that name or id.
///
/// A student whose roster row does not say which class they are in cannot be
/// shown to belong to the targeted one, so a class-targeted notice is withheld
/// rather than broadcast.
bool _matchesTarget(String? target, String? name, String? id) {
  if (target == null || target.trim().isEmpty) return true;
  final wanted = target.trim().toLowerCase();
  return wanted == (name ?? '').trim().toLowerCase() ||
      wanted == (id ?? '').trim().toLowerCase();
}
