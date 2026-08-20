import 'package:fpdart/fpdart.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/entities/message.dart';
import '../../domain/entities/message_thread.dart';
import '../../domain/repositories/message_repository.dart';

class SupabaseMessageRepository implements MessageRepository {
  SupabaseMessageRepository(this._client);
  final SupabaseClient _client;

  Future<String> _getSchoolId() async {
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

  SenderRole _parseRole(String role) {
    switch (role) {
      case 'teacher':
        return SenderRole.teacher;
      case 'admin':
        return SenderRole.admin;
      case 'student':
      default:
        return SenderRole.student;
    }
  }

  @override
  Future<Either<String, ({String id, String name})>> findAdminContact() async {
    try {
      final rows = await _client
          .from('profiles')
          .select('id, full_name')
          .eq('role', 'admin')
          .limit(1);
      if (rows.isEmpty) {
        return const Left(
          'No admin profile is available for this school. Add an admin user in Supabase first.',
        );
      }
      final admin = rows.first;
      return Right((
        id: admin['id'] as String,
        name: (admin['full_name'] as String?)?.trim().isNotEmpty == true
            ? admin['full_name'] as String
            : 'Front Office',
      ));
    } catch (e) {
      return Left(e.toString());
    }
  }

  MessageThread _mapThread(Map<String, dynamic> r) {
    return MessageThread(
      id: r['id'] as String,
      partyAId: r['party_a_id'] as String,
      partyAName: r['party_a_name'] as String,
      partyARole: _parseRole(r['party_a_role'] as String),
      partyBId: r['party_b_id'] as String,
      partyBName: r['party_b_name'] as String,
      partyBRole: _parseRole(r['party_b_role'] as String),
      lastMessagePreview: r['last_message_preview'] as String?,
      lastMessageAt: r['last_message_at'] != null ? DateTime.parse(r['last_message_at'] as String) : null,
      unreadForA: r['unread_for_a'] as int? ?? 0,
      unreadForB: r['unread_for_b'] as int? ?? 0,
    );
  }

  Message _mapMessage(Map<String, dynamic> r) {
    return Message(
      id: r['id'] as String,
      threadId: r['thread_id'] as String,
      senderId: r['sender_id'] as String,
      senderName: r['sender_name'] as String,
      senderRole: _parseRole(r['sender_role'] as String),
      body: r['body'] as String,
      sentAt: DateTime.parse(r['sent_at'] as String),
      isRead: r['is_read'] as bool? ?? false,
    );
  }

  @override
  Future<Either<String, MessageThread>> getOrCreateThread({
    required String partyAId,
    required String partyAName,
    required SenderRole partyARole,
    required String partyBId,
    required String partyBName,
    required SenderRole partyBRole,
  }) async {
    try {
      final schoolId = await _getSchoolId();

      final rows = await _client
          .from('message_threads')
          .select()
          .or('and(party_a_id.eq.$partyAId,party_b_id.eq.$partyBId),and(party_a_id.eq.$partyBId,party_b_id.eq.$partyAId)')
          .isFilter('deleted_at', null);

      if (rows.isNotEmpty) {
        return Right(_mapThread(rows.first));
      }

      final newRow = await _client.from('message_threads').insert({
        'school_id': schoolId,
        'party_a_id': partyAId,
        'party_a_name': partyAName,
        'party_a_role': partyARole.name,
        'party_b_id': partyBId,
        'party_b_name': partyBName,
        'party_b_role': partyBRole.name,
        'unread_for_a': 0,
        'unread_for_b': 0,
      }).select().single();

      return Right(_mapThread(newRow));
    } catch (e) {
      return Left(e.toString());
    }
  }

  @override
  Stream<List<Message>> watchMessages(String threadId) {
    return _client
        .from('messages')
        .stream(primaryKey: ['id'])
        .eq('thread_id', threadId)
        .map((rows) {
          final list = rows.map(_mapMessage).toList();
          list.sort((a, b) => a.sentAt.compareTo(b.sentAt));
          return list;
        });
  }

  @override
  Future<Either<String, Message>> sendMessage({
    required String threadId,
    required String senderId,
    required String senderName,
    required SenderRole senderRole,
    required String body,
  }) async {
    try {
      final trimmed = body.trim();
      if (trimmed.isEmpty) return const Left('Message cannot be empty.');

      final schoolId = await _getSchoolId();

      final threadRow = await _client
          .from('message_threads')
          .select()
          .eq('id', threadId)
          .isFilter('deleted_at', null)
          .maybeSingle();

      if (threadRow == null) return const Left('Conversation not found.');
      final thread = _mapThread(threadRow);

      final msgRow = await _client.from('messages').insert({
        'school_id': schoolId,
        'thread_id': threadId,
        'sender_id': senderId,
        'sender_name': senderName,
        'sender_role': senderRole.name,
        'body': trimmed,
        'sent_at': DateTime.now().toIso8601String(),
        'is_read': false,
      }).select().single();

      final message = _mapMessage(msgRow);

      final isPartyA = thread.partyAId == senderId;
      await _client.from('message_threads').update({
        'last_message_preview': trimmed,
        'last_message_at': message.sentAt.toIso8601String(),
        'unread_for_a': isPartyA ? thread.unreadForA : thread.unreadForA + 1,
        'unread_for_b': isPartyA ? thread.unreadForB + 1 : thread.unreadForB,
      }).eq('id', threadId);

      return Right(message);
    } catch (e) {
      return Left(e.toString());
    }
  }

  @override
  Stream<List<MessageThread>> watchThreadsFor(String partyId) {
    return _client
        .from('message_threads')
        .stream(primaryKey: ['id'])
        .map((rows) {
          final threads = rows
              .map(_mapThread)
              .where((t) => t.partyAId == partyId || t.partyBId == partyId)
              .toList();
          threads.sort((a, b) => (b.lastMessageAt ?? DateTime(0))
              .compareTo(a.lastMessageAt ?? DateTime(0)));
          return threads;
        });
  }

  @override
  Future<Either<String, Unit>> markThreadRead({
    required String threadId,
    required String readerId,
  }) async {
    try {
      final threadRow = await _client
          .from('message_threads')
          .select()
          .eq('id', threadId)
          .isFilter('deleted_at', null)
          .maybeSingle();

      if (threadRow == null) return const Left('Conversation not found.');
      final thread = _mapThread(threadRow);

      final isPartyA = thread.partyAId == readerId;

      await _client.from('message_threads').update({
        'unread_for_a': isPartyA ? 0 : thread.unreadForA,
        'unread_for_b': isPartyA ? thread.unreadForB : 0,
      }).eq('id', threadId);

      await _client
          .from('messages')
          .update({'is_read': true})
          .eq('thread_id', threadId)
          .neq('sender_id', readerId);

      return const Right(unit);
    } catch (e) {
      return Left(e.toString());
    }
  }
}
