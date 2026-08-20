import 'dart:async';

import 'package:fpdart/fpdart.dart';

import '../../../../../core/persistence/hive_boxes.dart';
import '../../../../../core/persistence/id_sequence.dart';
import '../../../../../core/persistence/json_box_store.dart';
import '../../../domain/entities/message.dart';
import '../../../domain/entities/message_thread.dart';
import '../../../domain/repositories/message_repository.dart';
import '../../persistence/messaging_json.dart';

class MockMessageRepository implements MessageRepository {
  MockMessageRepository() {
    // Conversations are now durable. A student↔teacher exchange used to be
    // wiped on every launch, which for a messaging feature reads as the app
    // losing the conversation rather than as a missing feature.
    final storedThreads = _threadStore.readAll();
    if (storedThreads.isEmpty) {
      // Nothing on disk yet, so there's nothing to scan for the highest
      // existing sequence number — start from the floor directly. This must
      // happen BEFORE _seed(), since _seed() calls _nextId(), which reads
      // _idSeq. Assigning it after _seed() (as before) left _idSeq
      // unread/uninitialized during seeding, throwing a
      // LateInitializationError on first launch.
      _idSeq = 1000;
      _seed();
      _persistThreads();
      for (final entry in _messagesByThread.entries) {
        persistInBackground(
          _messageStore.put(entry.key, entry.value),
          'seed messages',
        );
      }
    } else {
      for (final t in storedThreads) {
        _threads[t.id] = t;
        _messagesByThread[t.id] = _messageStore.read(_messagesKey(t.id));
      }
      _idSeq = highestSequenceAcross(
        [
          ..._threads.keys,
          for (final list in _messagesByThread.values) ...list.map((m) => m.id),
        ],
        const ['msg-', 'thread-'],
        floor: 1000,
      );
    }
  }

  // Separate boxes: thread headers are one row each, while a thread's messages
  // are stored as one list under the thread id. Keeping them apart means each
  // store's decoder only ever sees its own shape.
  static String _messagesKey(String threadId) => threadId;

  final _threadStore = JsonBoxStore<MessageThread>(
    HiveBoxes.messageThreads,
    encode: messageThreadToJson,
    decode: messageThreadFromJson,
    idOf: (t) => t.id,
  );
  final _messageStore = JsonListStore<Message>(
    HiveBoxes.messages,
    encode: messageToJson,
    decode: messageFromJson,
  );

  final Map<String, List<Message>> _messagesByThread = {};

  @override
  Future<Either<String, ({String id, String name})>> findAdminContact() async =>
      const Right((id: 'demo-admin', name: 'Front Office'));
  final Map<String, MessageThread> _threads = {};
  final Map<String, StreamController<List<Message>>> _messageControllers = {};
  final _threadsController = StreamController<List<MessageThread>>.broadcast();
  late int _idSeq;

  String _nextId() => 'msg-${_idSeq++}';

  void _persistThreads() {
    for (final t in _threads.values) {
      persistInBackground(_threadStore.put(t), 'thread ${t.id}');
    }
  }

  /// Mirror a thread's header and its message list to disk. Write-behind: the
  /// in-memory maps have already been updated and are what every read uses.
  void _persistThread(String threadId, List<Message> messages) {
    persistInBackground(
      _messageStore.put(_messagesKey(threadId), messages),
      'messages for $threadId',
    );
    final thread = _threads[threadId];
    if (thread != null) {
      persistInBackground(_threadStore.put(thread), 'thread $threadId');
    }
  }

  void _seed() {
    final studentTeacherThread = MessageThread(
      id: 'thread-student-teacher-demo',
      partyAId: 'demo-student',
      partyAName: 'Ali Hassan',
      partyARole: SenderRole.student,
      partyBId: 'demo-teacher-ayesha',
      partyBName: 'Ayesha Khan',
      partyBRole: SenderRole.teacher,
      lastMessagePreview: 'Office hours are 1:30–2:30 PM.',
      lastMessageAt: DateTime.now().subtract(const Duration(days: 1)),
    );
    _threads[studentTeacherThread.id] = studentTeacherThread;
    _messagesByThread[studentTeacherThread.id] = [
      Message(
        id: _nextId(),
        threadId: studentTeacherThread.id,
        senderId: studentTeacherThread.partyBId,
        senderName: studentTeacherThread.partyBName,
        senderRole: SenderRole.teacher,
        body:
            'Office hours are Mon–Fri, 1:30–2:30 PM. Feel free to message me here anytime.',
        sentAt: DateTime.now().subtract(const Duration(days: 1)),
        isRead: true,
      ),
    ];

    final teacherAdminThread = MessageThread(
      id: 'thread-teacher-admin-demo',
      partyAId: 'demo-teacher-ayesha',
      partyAName: 'Ayesha Khan',
      partyARole: SenderRole.teacher,
      partyBId: 'demo-admin',
      partyBName: 'Front Office',
      partyBRole: SenderRole.admin,
    );
    _threads[teacherAdminThread.id] = teacherAdminThread;
    _messagesByThread[teacherAdminThread.id] = [];
  }

  StreamController<List<Message>> _msgController(String threadId) =>
      _messageControllers.putIfAbsent(
        threadId,
        () => StreamController<List<Message>>.broadcast(),
      );

  List<MessageThread> _threadsSnapshotFor(String partyId) => _threads.values
      .where((t) => t.partyAId == partyId || t.partyBId == partyId)
      .toList()
    ..sort((a, b) =>
        (b.lastMessageAt ?? DateTime(0)).compareTo(a.lastMessageAt ?? DateTime(0)));

  @override
  Future<Either<String, MessageThread>> getOrCreateThread({
    required String partyAId,
    required String partyAName,
    required SenderRole partyARole,
    required String partyBId,
    required String partyBName,
    required SenderRole partyBRole,
  }) async {
    final existing = _threads.values.where((t) =>
        (t.partyAId == partyAId && t.partyBId == partyBId) ||
        (t.partyAId == partyBId && t.partyBId == partyAId));
    if (existing.isNotEmpty) return Right(existing.first);

    final thread = MessageThread(
      id: 'thread-${_idSeq++}',
      partyAId: partyAId,
      partyAName: partyAName,
      partyARole: partyARole,
      partyBId: partyBId,
      partyBName: partyBName,
      partyBRole: partyBRole,
    );
    _threads[thread.id] = thread;
    _messagesByThread[thread.id] = [];
    persistInBackground(_threadStore.put(thread), 'thread ${thread.id}');
    persistInBackground(
      _messageStore.put(_messagesKey(thread.id), const []),
      'messages for ${thread.id}',
    );
    _threadsController.add(_threads.values.toList());
    return Right(thread);
  }

  @override
  Stream<List<Message>> watchMessages(String threadId) async* {
    yield List.unmodifiable(_messagesByThread[threadId] ?? const []);
    yield* _msgController(threadId).stream;
  }

  @override
  Future<Either<String, Message>> sendMessage({
    required String threadId,
    required String senderId,
    required String senderName,
    required SenderRole senderRole,
    required String body,
  }) async {
    final trimmed = body.trim();
    if (trimmed.isEmpty) return const Left('Message cannot be empty.');

    final thread = _threads[threadId];
    if (thread == null) return const Left('Conversation not found.');

    final message = Message(
      id: _nextId(),
      threadId: threadId,
      senderId: senderId,
      senderName: senderName,
      senderRole: senderRole,
      body: trimmed,
      sentAt: DateTime.now(),
    );
    final list = _messagesByThread.putIfAbsent(threadId, () => []);
    list.add(message);
    _msgController(threadId).add(List.unmodifiable(list));

    final isPartyA = thread.partyAId == senderId;
    _threads[threadId] = thread.copyWith(
      lastMessagePreview: trimmed,
      lastMessageAt: message.sentAt,
      unreadForA: isPartyA ? thread.unreadForA : thread.unreadForA + 1,
      unreadForB: isPartyA ? thread.unreadForB + 1 : thread.unreadForB,
    );
    _persistThread(threadId, list);
    _threadsController.add(_threads.values.toList());

    return Right(message);
  }

  @override
  Stream<List<MessageThread>> watchThreadsFor(String partyId) async* {
    yield _threadsSnapshotFor(partyId);
    yield* _threadsController.stream.map((_) => _threadsSnapshotFor(partyId));
  }

  @override
  Future<Either<String, Unit>> markThreadRead({
    required String threadId,
    required String readerId,
  }) async {
    final thread = _threads[threadId];
    if (thread == null) return const Left('Conversation not found.');

    final isPartyA = thread.partyAId == readerId;
    _threads[threadId] = thread.copyWith(
      unreadForA: isPartyA ? 0 : thread.unreadForA,
      unreadForB: isPartyA ? thread.unreadForB : 0,
    );

    final msgs = _messagesByThread[threadId] ?? [];
    _messagesByThread[threadId] = [
      for (final m in msgs) m.senderId != readerId ? m.copyWith(isRead: true) : m,
    ];
    _persistThread(threadId, _messagesByThread[threadId]!);
    _msgController(threadId).add(List.unmodifiable(_messagesByThread[threadId]!));
    _threadsController.add(_threads.values.toList());
    return const Right(unit);
  }
}
