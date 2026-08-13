/// SMS (one-way broadcast) wiring + controller + realtime stream.
///
/// Offline fallback to the Hive mock if Supabase isn't configured/reachable —
/// same guard pattern used by messaging's [messageRepositoryProvider].
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/di/providers.dart';
import '../../../../core/config/app_config.dart';
import '../../data/datasources/sms_remote_data_source.dart';
import '../../data/repositories/mock/in_memory_sms_repository.dart';
import '../../data/repositories/supabase_sms_repository.dart';
import '../../domain/entities/sms_message.dart';
import '../../domain/repositories/sms_repository.dart';

final smsRepositoryProvider = Provider<SmsRepository>((ref) {
  if (!AppConfig.isConfigured || !supabaseIsReady) {
    return InMemorySmsRepository();
  }
  return SupabaseSmsRepository(
    SmsRemoteDataSource(ref.watch(supabaseClientProvider)),
  );
});

/// Live sent-SMS log — updates the moment any device sends a new broadcast,
/// no manual refresh needed.
final smsMessagesStreamProvider = StreamProvider<List<SmsMessage>>((ref) {
  final repo = ref.watch(smsRepositoryProvider);
  if (!AppConfig.isConfigured || !supabaseIsReady) {
    return Stream.fromFuture(repo.fetchSent());
  }
  return ref
      .watch(supabaseClientProvider)
      .from('sms_messages')
      .stream(primaryKey: ['id'])
      .asyncMap((_) => repo.fetchSent());
});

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
