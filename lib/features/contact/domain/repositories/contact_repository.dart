/// Repository interface (domain layer) for contacting the administrator.
/// Presentation depends on this abstraction, never on the concrete
/// implementation directly.
library;

import 'package:fpdart/fpdart.dart';

import '../../../../core/error/failure.dart';
import '../entities/contact_request.dart';

abstract class ContactRepository {
  /// Sends [request] to the administrator. No backend is involved — the
  /// concrete implementation opens the device's email client via `mailto:`.
  Future<Either<Failure, Unit>> sendMessage(ContactRequest request);
}