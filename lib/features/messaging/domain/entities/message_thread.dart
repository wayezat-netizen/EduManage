import 'message.dart';

/// A two-party conversation (student↔teacher, or teacher↔admin). The model is
/// deliberately symmetric — "A" and "B" — so the same thread serves whichever
/// side is currently signed in; helper getters resolve "the other party" and
/// "my unread count" relative to a viewer id.
class MessageThread {
  const MessageThread({
    required this.id,
    required this.partyAId,
    required this.partyAName,
    required this.partyARole,
    required this.partyBId,
    required this.partyBName,
    required this.partyBRole,
    this.lastMessagePreview,
    this.lastMessageAt,
    this.unreadForA = 0,
    this.unreadForB = 0,
  });

  final String id;
  final String partyAId;
  final String partyAName;
  final SenderRole partyARole;
  final String partyBId;
  final String partyBName;
  final SenderRole partyBRole;
  final String? lastMessagePreview;
  final DateTime? lastMessageAt;
  final int unreadForA;
  final int unreadForB;

  bool _isA(String viewerId) => viewerId == partyAId;

  String otherNameFor(String viewerId) => _isA(viewerId) ? partyBName : partyAName;
  String otherIdFor(String viewerId) => _isA(viewerId) ? partyBId : partyAId;
  SenderRole otherRoleFor(String viewerId) => _isA(viewerId) ? partyBRole : partyARole;
  int unreadFor(String viewerId) => _isA(viewerId) ? unreadForA : unreadForB;

  MessageThread copyWith({
    String? lastMessagePreview,
    DateTime? lastMessageAt,
    int? unreadForA,
    int? unreadForB,
  }) {
    return MessageThread(
      id: id,
      partyAId: partyAId,
      partyAName: partyAName,
      partyARole: partyARole,
      partyBId: partyBId,
      partyBName: partyBName,
      partyBRole: partyBRole,
      lastMessagePreview: lastMessagePreview ?? this.lastMessagePreview,
      lastMessageAt: lastMessageAt ?? this.lastMessageAt,
      unreadForA: unreadForA ?? this.unreadForA,
      unreadForB: unreadForB ?? this.unreadForB,
    );
  }
}