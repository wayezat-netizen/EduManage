/// Supabase-backed [SmsRepository]. Presentation layer is untouched — it
/// only ever depended on the domain interface.
library;

import '../../domain/entities/sms_message.dart';
import '../../domain/repositories/sms_repository.dart';
import '../datasources/sms_remote_data_source.dart';

class SupabaseSmsRepository implements SmsRepository {
  SupabaseSmsRepository(this._ds);
  final SmsRemoteDataSource _ds;

  @override
  Future<List<SmsMessage>> fetchSent() => _ds.fetchSent();

  @override
  Future<void> send({
    required String recipientGroup,
    String? category,
    required String message,
    required int recipientCount,
    String? targetDescription,
  }) => _ds.send(
    recipientGroup: recipientGroup,
    category: category,
    message: message,
    recipientCount: recipientCount,
    targetDescription: targetDescription,
  );
}
