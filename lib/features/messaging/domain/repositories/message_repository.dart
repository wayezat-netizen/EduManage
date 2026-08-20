import 'package:fpdart/fpdart.dart';

import '../entities/message.dart';
import '../entities/message_thread.dart';

abstract class MessageRepository {
  /// The front-office admin a teacher can message. Remote implementations
  /// resolve this to a real `profiles.id` UUID; demo implementations return
  /// the local demo admin.
  Future<Either<String, ({String id, String name})>> findAdminContact();

  /// Finds the existing thread between the two parties, or creates one.
  Future<Either<String, MessageThread>> getOrCreateThread({
    required String partyAId,
    required String partyAName,
    required SenderRole partyARole,
    required String partyBId,
    required String partyBName,
    required SenderRole partyBRole,
  });

  /// Reactive message list for one thread (emits current state, then updates).
  Stream<List<Message>> watchMessages(String threadId);

  Future<Either<String, Message>> sendMessage({
    required String threadId,
    required String senderId,
    required String senderName,
    required SenderRole senderRole,
    required String body,
  });

  /// Reactive list of every thread a given party (student/teacher/admin id)
  /// is part of — used for teacher/admin inbox views.
  Stream<List<MessageThread>> watchThreadsFor(String partyId);

  Future<Either<String, Unit>> markThreadRead({
    required String threadId,
    required String readerId,
  });
}
