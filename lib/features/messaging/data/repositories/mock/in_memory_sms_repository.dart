/// Phase-1 in-memory [SmsRepository] — the sent-SMS log, no real gateway.
library;

import '../../../../../core/persistence/hive_boxes.dart';
import '../../../../../core/persistence/id_sequence.dart';
import '../../../../../core/persistence/json_box_store.dart';
import '../../../domain/entities/sms_message.dart';
import '../../../domain/repositories/sms_repository.dart';
import '../../persistence/messaging_json.dart';

class InMemorySmsRepository implements SmsRepository {
  InMemorySmsRepository() {
    // The sent-SMS log is a record of what the school actually broadcast, so it
    // has to outlive the session — "View SMS" used to reset to the two seeded
    // rows on every launch.
    if (_store.isEmpty) {
      _store.putAll(_sent);
    } else {
      _sent
        ..clear()
        ..addAll(_store.readAll());
    }
    _seq = highestSequence(_sent.map((s) => s.id), 'sms-', floor: 100);
  }

  final _store = JsonBoxStore<SmsMessage>(
    HiveBoxes.smsMessages,
    encode: smsMessageToJson,
    decode: smsMessageFromJson,
    idOf: (s) => s.id,
  );

  final List<SmsMessage> _sent = [
    SmsMessage(
      id: 'sms-01',
      recipientGroup: SmsRecipient.student,
      category: 'HOLIDAYS',
      message: 'School closed on 14th August for Independence Day.',
      recipientCount: 240,
      sentAt: DateTime.now().subtract(const Duration(days: 2)),
      targetDescription: 'Full Class: Grade 10 - A',
    ),
    SmsMessage(
      id: 'sms-02',
      recipientGroup: SmsRecipient.teacher,
      message: 'Staff meeting tomorrow at 8:00 AM in the conference room.',
      recipientCount: 18,
      sentAt: DateTime.now().subtract(const Duration(days: 4)),
      targetDescription: 'All Teachers',
    ),
  ];
  late int _seq;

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
    String? targetDescription,
  }) async {
    final sms = SmsMessage(
      id: 'sms-${++_seq}',
      recipientGroup: recipientGroup,
      category: category,
      message: message,
      recipientCount: recipientCount,
      sentAt: DateTime.now(),
      targetDescription: targetDescription,
    );
    _sent.add(sms);
    persistInBackground(_store.put(sms), 'sms ${sms.id}');
  }
}
