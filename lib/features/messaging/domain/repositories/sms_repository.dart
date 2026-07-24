/// Repository interface (domain) for the one-way SMS broadcast log (audit §B.6).
library;

import '../entities/sms_message.dart';

abstract class SmsRepository {
  Future<List<SmsMessage>> fetchSent();

  Future<void> send({
    required String recipientGroup,
    String? category,
    required String message,
    required int recipientCount,
    String? targetDescription,
  });
}
