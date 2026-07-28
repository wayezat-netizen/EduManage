/// Contact module dependency wiring. There is only one implementation — no
/// Phase-1/Phase-2 swap point, since this feature never talks to a backend.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repositories/mock/in_memory_contact_repository.dart';
import '../../domain/repositories/contact_repository.dart';

final contactRepositoryProvider = Provider<ContactRepository>(
  (ref) => InMemoryContactRepository(),
);