/// Raw Supabase reads/writes for sms_messages (the sent-SMS broadcast log).
library;

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/entities/sms_message.dart';

class SmsRemoteDataSource {
  SmsRemoteDataSource(this._client);
  final SupabaseClient _client;

  Future<String> getSchoolId() async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) throw StateError('No authenticated user found.');
    final rows = await _client
        .from('profiles')
        .select('school_id')
        .eq('id', userId)
        .limit(1);
    if (rows.isEmpty) throw StateError('User profile not found.');
    return rows.first['school_id'] as String;
  }

  SmsMessage _mapMessage(Map<String, dynamic> r) => SmsMessage(
    id: r['id'] as String,
    recipientGroup: r['recipient_group'] as String,
    category: r['category'] as String?,
    message: r['message'] as String,
    recipientCount: r['recipient_count'] as int? ?? 0,
    sentAt: DateTime.parse(r['sent_at'] as String),
    targetDescription: r['target_description'] as String?,
  );

  Future<List<SmsMessage>> fetchSent() async {
    final rows = await _client
        .from('sms_messages')
        .select()
        .order('sent_at', ascending: false);
    return rows.map<SmsMessage>(_mapMessage).toList();
  }

  Future<void> send({
    required String recipientGroup,
    String? category,
    required String message,
    required int recipientCount,
    String? targetDescription,
  }) async {
    final schoolId = await getSchoolId();
    await _client.from('sms_messages').insert({
      'school_id': schoolId,
      'recipient_group': recipientGroup,
      'category': category,
      'message': message,
      'recipient_count': recipientCount,
      'target_description': targetDescription,
    });
  }
}
