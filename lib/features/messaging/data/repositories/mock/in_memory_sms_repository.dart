/// Phase-1 in-memory [SmsRepository] — the sent-SMS log, no real gateway.
library;

import '../../../domain/entities/sms_message.dart';
import '../../../domain/repositories/sms_repository.dart';

class InMemorySmsRepository implements SmsRepository {
  final List<SmsMessage> _sent = [
    SmsMessage(
      id: 'sms-01',
      recipientGroup: SmsRecipient.student,
      category: 'HOLIDAYS',
      message: 'School closed on 14th August for Independence Day.',
      recipientCount: 240,
      sentAt: DateTime(2026, 8, 12),
    ),
    SmsMessage(
      id: 'sms-02',
      recipientGroup: SmsRecipient.teacher,
      message: 'Staff meeting tomorrow at 8:00 AM in the conference room.',
      recipientCount: 18,
      sentAt: DateTime(2026, 8, 10),
    ),
  ];
  var _seq = 100;

  @override
  Future<List<SmsMessage>> fetchSent() async {
    final list = [..._sent]..sort((a, b) => b.sentAt.compareTo(a.sentAt));
    return list;
  }

  @override
  Future<void> send({
    required String recipientGroup,
    String? category,
    required String message,
    required int recipientCount,
  }) async {
    _sent.add(
      SmsMessage(
        id: 'sms-${++_seq}',
        recipientGroup: recipientGroup,
        category: category,
        message: message,
        recipientCount: recipientCount,
        sentAt: DateTime.now(),
      ),
    );
  }
}
