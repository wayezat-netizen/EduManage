/// Hand-written JSON mappers for the messaging entities (broadcast SMS log and
/// the two-way conversation messages).
///
/// Same DTO-mapper convention as `finance_json.dart` / `student_json.dart`.
library;

import '../../domain/entities/message.dart';
import '../../domain/entities/message_thread.dart';
import '../../domain/entities/sms_message.dart';

Map<String, dynamic> smsMessageToJson(SmsMessage s) => {
  'id': s.id,
  'recipientGroup': s.recipientGroup,
  'message': s.message,
  'recipientCount': s.recipientCount,
  'sentAt': s.sentAt.toIso8601String(),
  if (s.category != null) 'category': s.category,
  if (s.targetDescription != null) 'targetDescription': s.targetDescription,
};

SmsMessage smsMessageFromJson(Map<String, dynamic> json) => SmsMessage(
  id: json['id'] as String,
  recipientGroup: json['recipientGroup'] as String,
  category: json['category'] as String?,
  message: json['message'] as String,
  recipientCount: (json['recipientCount'] as num).toInt(),
  sentAt: DateTime.parse(json['sentAt'] as String),
  targetDescription: json['targetDescription'] as String?,
);

// ── Two-way messaging ──────────────────────────────────────────────────────

SenderRole _role(Object? v) => SenderRole.values.firstWhere(
  (r) => r.name == v,
  orElse: () => SenderRole.student,
);

Map<String, dynamic> messageToJson(Message m) => {
  'id': m.id,
  'threadId': m.threadId,
  'senderId': m.senderId,
  'senderName': m.senderName,
  'senderRole': m.senderRole.name,
  'body': m.body,
  'sentAt': m.sentAt.toIso8601String(),
  'isRead': m.isRead,
};

Message messageFromJson(Map<String, dynamic> json) => Message(
  id: json['id'] as String,
  threadId: json['threadId'] as String,
  senderId: json['senderId'] as String,
  senderName: json['senderName'] as String,
  senderRole: _role(json['senderRole']),
  body: json['body'] as String,
  sentAt: DateTime.parse(json['sentAt'] as String),
  isRead: json['isRead'] as bool? ?? false,
);

Map<String, dynamic> messageThreadToJson(MessageThread t) => {
  'id': t.id,
  'partyAId': t.partyAId,
  'partyAName': t.partyAName,
  'partyARole': t.partyARole.name,
  'partyBId': t.partyBId,
  'partyBName': t.partyBName,
  'partyBRole': t.partyBRole.name,
  'unreadForA': t.unreadForA,
  'unreadForB': t.unreadForB,
  if (t.lastMessagePreview != null) 'lastMessagePreview': t.lastMessagePreview,
  if (t.lastMessageAt != null)
    'lastMessageAt': t.lastMessageAt!.toIso8601String(),
};

MessageThread messageThreadFromJson(Map<String, dynamic> json) => MessageThread(
  id: json['id'] as String,
  partyAId: json['partyAId'] as String,
  partyAName: json['partyAName'] as String,
  partyARole: _role(json['partyARole']),
  partyBId: json['partyBId'] as String,
  partyBName: json['partyBName'] as String,
  partyBRole: _role(json['partyBRole']),
  lastMessagePreview: json['lastMessagePreview'] as String?,
  lastMessageAt: json['lastMessageAt'] == null
      ? null
      : DateTime.tryParse(json['lastMessageAt'] as String),
  unreadForA: (json['unreadForA'] as num?)?.toInt() ?? 0,
  unreadForB: (json['unreadForB'] as num?)?.toInt() ?? 0,
);
