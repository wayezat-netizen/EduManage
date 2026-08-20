import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/di/providers.dart';
import '../../../../core/config/app_config.dart';
import '../../../auth/data/repositories/mock_auth_repository.dart';
import '../../../auth/domain/entities/app_user.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../data/repositories/mock/mock_message_repository.dart';
import '../../data/repositories/supabase_message_repository.dart';
import '../../data/static/messaging_roster.dart'
    show studentClassTeacherRoster;
import '../../domain/entities/message.dart';
import '../../domain/entities/message_thread.dart';
import '../../domain/repositories/message_repository.dart';

final messageRepositoryProvider = Provider<MessageRepository>((ref) {
  final userId = ref.watch(authControllerProvider).valueOrNull?.id;
  // Demo identities (for example `demo-admin`) are deliberately readable
  // labels, not database UUIDs. Sending them to Supabase's UUID columns makes
  // the Admin tab fail before it can render. Keep the entire demo chat on its
  // persisted local repository; real authenticated accounts still use
  // Supabase.
  final isDemoIdentity = userId?.startsWith('demo-') ?? true;
  if (!AppConfig.isConfigured || !supabaseIsReady || isDemoIdentity) {
    return MockMessageRepository();
  }
  return SupabaseMessageRepository(ref.watch(supabaseClientProvider));
});

/// Looks up a demo user's display name by id (used to name the *other* party
/// in a thread before that party has ever opened the chat themselves).
String _nameFor(String userId) {
  final match = demoAccounts.where((a) => a.user.id == userId);
  return match.isEmpty ? userId : match.first.user.fullName;
}

/// Current signed-in user, required for every messaging screen. The router
/// already keeps unauthenticated users out of these shells, so this should
/// only ever be null for a single frame while auth resolves.
AppUser? _currentUser(Ref ref) => ref.watch(authControllerProvider).valueOrNull;

/// Thread between the signed-in student and their class teacher, resolved via
/// the static [studentClassTeacherRoster] (Phase 2: replace with a real
/// `classes.class_teacher_id` lookup).
final studentTeacherThreadProvider = FutureProvider<MessageThread>((ref) async {
  final student = _currentUser(ref);
  if (student == null) throw StateError('Not signed in.');

  final teacherId = studentClassTeacherRoster[student.id];
  if (teacherId == null) {
    throw StateError(
      'No class teacher assigned for ${student.fullName}. '
      'Add an entry in messaging_roster.dart.',
    );
  }

  final repo = ref.watch(messageRepositoryProvider);
  final result = await repo.getOrCreateThread(
    partyAId: student.id,
    partyAName: student.fullName,
    partyARole: SenderRole.student,
    partyBId: teacherId,
    partyBName: _nameFor(teacherId),
    partyBRole: SenderRole.teacher,
  );
  return result.match((l) => throw Exception(l), (r) => r);
});

/// Thread between the signed-in teacher and this school's actual admin.
final teacherAdminThreadProvider = FutureProvider<MessageThread>((ref) async {
  final teacher = _currentUser(ref);
  if (teacher == null) throw StateError('Not signed in.');

  final repo = ref.watch(messageRepositoryProvider);
  final admin = await repo.findAdminContact();
  final contact = admin.match((failure) => throw Exception(failure), (value) => value);
  final result = await repo.getOrCreateThread(
    partyAId: teacher.id,
    partyAName: teacher.fullName,
    partyARole: SenderRole.teacher,
    partyBId: contact.id,
    partyBName: contact.name,
    partyBRole: SenderRole.admin,
  );
  return result.match((l) => throw Exception(l), (r) => r);
});

final messagesStreamProvider =
    StreamProvider.family<List<Message>, String>((ref, threadId) {
  return ref.watch(messageRepositoryProvider).watchMessages(threadId);
});

final threadsForPartyProvider =
    StreamProvider.family<List<MessageThread>, String>((ref, partyId) {
  return ref.watch(messageRepositoryProvider).watchThreadsFor(partyId);
});

class MessageComposerController extends StateNotifier<AsyncValue<void>> {
  MessageComposerController(this._repo) : super(const AsyncData(null));
  final MessageRepository _repo;

  Future<bool> send({
    required String threadId,
    required String senderId,
    required String senderName,
    required SenderRole senderRole,
    required String body,
  }) async {
    state = const AsyncLoading();
    final result = await _repo.sendMessage(
      threadId: threadId,
      senderId: senderId,
      senderName: senderName,
      senderRole: senderRole,
      body: body,
    );
    return result.match(
      (l) {
        state = AsyncError(l, StackTrace.current);
        return false;
      },
      (r) {
        state = const AsyncData(null);
        return true;
      },
    );
  }
}

final messageComposerControllerProvider =
    StateNotifierProvider<MessageComposerController, AsyncValue<void>>((ref) {
  return MessageComposerController(ref.watch(messageRepositoryProvider));
});
