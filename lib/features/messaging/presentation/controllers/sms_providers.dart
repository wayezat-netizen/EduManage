/// SMS (one-way broadcast) wiring + controller. Phase-1 in-memory.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repositories/mock/in_memory_sms_repository.dart';
import '../../domain/entities/sms_message.dart';
import '../../domain/repositories/sms_repository.dart';

final smsRepositoryProvider = Provider<SmsRepository>(
  (ref) => InMemorySmsRepository(),
);

class SmsController extends AsyncNotifier<List<SmsMessage>> {
  @override
  Future<List<SmsMessage>> build() async =>
      ref.watch(smsRepositoryProvider).fetchSent();

  Future<void> send({
    required String recipientGroup,
    String? category,
    required String message,
    required int recipientCount,
    String? targetDescription,
  }) async {
    await ref
        .read(smsRepositoryProvider)
        .send(
          recipientGroup: recipientGroup,
          category: category,
          message: message,
          recipientCount: recipientCount,
          targetDescription: targetDescription,
        );
    state = const AsyncLoading();
    state = AsyncData(await ref.read(smsRepositoryProvider).fetchSent());
  }
}

final smsControllerProvider =
    AsyncNotifierProvider<SmsController, List<SmsMessage>>(SmsController.new);
