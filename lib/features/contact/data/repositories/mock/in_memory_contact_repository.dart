/// The only [ContactRepository] implementation — no Supabase, no backend.
/// Opens the device's default email app pre-filled with the message via a
/// `mailto:` link (using `url_launcher`). Named "in_memory" to match the
/// rest of this codebase's Phase-1 mock-repository naming convention, even
/// though there's no in-memory data to store here — nothing to persist.
library;

import 'package:fpdart/fpdart.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../../core/error/failure.dart';
import '../../../domain/entities/contact_request.dart';
import '../../../domain/repositories/contact_repository.dart';

/// The school administrator's email. Update this to the real inbox.
const adminContactEmail = 'admin@edumanage.pk';

class InMemoryContactRepository implements ContactRepository {
  @override
  Future<Either<Failure, Unit>> sendMessage(ContactRequest request) async {
    final subject = Uri.encodeComponent(request.subject);
    final body = Uri.encodeComponent(
      'From: ${request.name} (${request.email})'
      '${request.phone != null && request.phone!.isNotEmpty ? '\nPhone: ${request.phone}' : ''}'
      '\n\n${request.message}',
    );

    final uri = Uri.parse('mailto:$adminContactEmail?subject=$subject&body=$body');

    try {
      final launched = await launchUrl(uri);
      if (!launched) {
        return const Left(
          UnknownFailure(
            'Could not open your email app. You can email the '
            'administrator directly at $adminContactEmail.',
          ),
        );
      }
      return const Right(unit);
    } catch (_) {
      return const Left(
        UnknownFailure(
          'Could not open your email app. You can email the '
          'administrator directly at $adminContactEmail.',
        ),
      );
    }
  }
}