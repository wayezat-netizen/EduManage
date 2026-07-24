/// Domain entity — a one-way broadcast SMS (audit §B.6). The reference site has
/// NO two-way messaging; SMS is a sent-log of broadcasts to Students / Teachers
/// / Staff, optionally tagged with a message category.
///
/// Pure Dart: no Flutter, no Supabase.
library;

import 'package:freezed_annotation/freezed_annotation.dart';

part 'sms_message.freezed.dart';

/// Broadcast recipient groups (audit §B.6).
class SmsRecipient {
  const SmsRecipient._();
  static const student = 'Student';
  static const teacher = 'Teacher';
  static const staff = 'Staff';
}

/// Student SMS categories (audit §B.6).
class SmsCategory {
  const SmsCategory._();
  static const values = <String>[
    'CURRICULAR',
    'STUDENT DEVELOPMENT',
    'HOLIDAYS',
    'GREETINGS',
    'ACADEMICS',
    'SSC',
    'HSSC',
    'CAMBRIDGE',
    'ABSENT',
    'ACCOUNT',
  ];
}

@freezed
class SmsMessage with _$SmsMessage {
  const factory SmsMessage({
    required String id,
    required String recipientGroup,
    String? category,
    required String message,
    required int recipientCount,
    required DateTime sentAt,
    String? targetDescription,
  }) = _SmsMessage;
}
