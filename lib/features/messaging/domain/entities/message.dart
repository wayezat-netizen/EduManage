/// A single chat message within a two-party [MessageThread]. Mock/in-memory
/// for Phase 1 — Phase 2 maps this straight onto a Supabase `messages` table.
enum SenderRole { student, teacher, admin }

class Message {
  const Message({
    required this.id,
    required this.threadId,
    required this.senderId,
    required this.senderName,
    required this.senderRole,
    required this.body,
    required this.sentAt,
    this.isRead = false,
  });

  final String id;
  final String threadId;
  final String senderId;
  final String senderName;
  final SenderRole senderRole;
  final String body;
  final DateTime sentAt;
  final bool isRead;

  Message copyWith({bool? isRead}) => Message(
        id: id,
        threadId: threadId,
        senderId: senderId,
        senderName: senderName,
        senderRole: senderRole,
        body: body,
        sentAt: sentAt,
        isRead: isRead ?? this.isRead,
      );
}