import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/di/providers.dart';
import '../../../../core/config/app_config.dart';
import '../../../auth/data/repositories/mock_auth_repository.dart';
import '../../../auth/domain/entities/app_user.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../school_setup/domain/entities/school_class.dart';
import '../../../school_setup/presentation/controllers/class_providers.dart';
import '../../../student/presentation/controllers/student_providers.dart';
import '../../../teachers/domain/entities/staff.dart';
import '../../../teachers/domain/entities/teacher_assignment.dart';
import '../../../teachers/presentation/controllers/staff_providers.dart';
import '../../data/repositories/mock/mock_message_repository.dart';
import '../../data/repositories/supabase_message_repository.dart';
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

/// The teacher a student may message: their class teacher.
class StudentTeacherContact {
  const StudentTeacherContact({required this.id, required this.name});

  final String id;
  final String name;
}

/// Resolves the signed-in student's class teacher from the school's real
/// class–teacher assignments — the same data My Classes and the Timetable
/// read.
///
/// Order of resolution:
///   1. `classes.teacher_id` for the class the student is enrolled in (the
///      class teacher proper), matched on class id and then on class name,
///      since offline seed ids and live section ids differ.
///   2. Any teacher with a teaching assignment for that class, so a school
///      that has not nominated a class teacher still has someone to write to.
///
/// Returns null rather than throwing when nothing resolves: a student with no
/// class teacher on file is a data gap for the office to fill, not a crash.
/// This replaced a hand-maintained `messaging_roster.dart`, which threw
/// `No class teacher assigned for ...` for every student not listed in it.
final studentClassTeacherProvider =
    FutureProvider<StudentTeacherContact?>((ref) async {
  final student = await ref.watch(currentStudentProvider.future);
  final classId = student?.classId ?? '';
  final className = (student?.className ?? '').trim();
  if (classId.isEmpty && className.isEmpty) return null;

  bool covers(String? id, String? name) =>
      (id != null && id.isNotEmpty && id == classId) ||
      (name != null &&
          className.isNotEmpty &&
          name.trim().toLowerCase() == className.toLowerCase());

  final classes = await ref
      .watch(classesProvider.future)
      .catchError((_) => const <SchoolClass>[]);
  for (final c in classes) {
    if (!covers(c.id, c.name)) continue;
    final teacherId = (c.teacherId ?? '').trim();
    if (teacherId.isEmpty) continue;
    final name = (c.teacherName ?? '').trim();
    return StudentTeacherContact(
      id: teacherId,
      name: name.isEmpty ? _nameFor(teacherId) : name,
    );
  }

  // No nominated class teacher — fall back to whoever actually teaches the
  // class, read from the same assignment table the teacher's own pages use.
  final staff = await ref
      .watch(staffRepositoryProvider)
      .fetchStaff()
      .then((r) => r.getOrElse((_) => const []))
      .catchError((_) => const <Staff>[]);
  for (final member in staff) {
    final assignments = await ref
        .watch(staffRepositoryProvider)
        .fetchAssignments(member.id)
        .then((r) => r.getOrElse((_) => const []))
        .catchError((_) => const <TeacherAssignment>[]);
    for (final a in assignments) {
      if (a.coversClass(classId, className)) {
        return StudentTeacherContact(id: member.id, name: member.fullName);
      }
    }
  }
  return null;
});

/// Thread between the signed-in student and their class teacher.
final studentTeacherThreadProvider = FutureProvider<MessageThread>((ref) async {
  final student = _currentUser(ref);
  if (student == null) throw StateError('Not signed in.');

  final teacher = await ref.watch(studentClassTeacherProvider.future);
  if (teacher == null) {
    throw StateError(
      'No class teacher is assigned to your class yet. '
      'Please ask the school office to assign one.',
    );
  }

  final repo = ref.watch(messageRepositoryProvider);
  final result = await repo.getOrCreateThread(
    partyAId: student.id,
    partyAName: student.fullName,
    partyARole: SenderRole.student,
    partyBId: teacher.id,
    partyBName: teacher.name,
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
