/// Resolves the currently logged-in AppUser to their Staff record, matched
/// by email (Phase-1 mock only -- AppUser has no staffId field yet). Once
/// Supabase auth links a real staffId to the session, replace the body here
/// with that direct lookup; every consumer of this provider stays the same.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../domain/entities/staff.dart';
import '../../data/repositories/mock/mock_staff_data.dart';
import 'staff_providers.dart';

/// The staffId of the currently logged-in user, or null if not a staff
/// member / not logged in.
final currentStaffIdProvider = Provider<String?>((ref) {
  final user = ref.watch(authControllerProvider).valueOrNull;
  if (user == null) return null;
  // Map demo account emails to staff IDs
  if (user.email == 'teacher@edumanage.pk') return 'staff-1';
  if (user.email == 'ayesha@edumanage.pk') return 'staff-5';
  if (user.email == 'wayez@edumanage.pk') return 'staff-6';
  if (user.email == 'hafsa@edumanage.pk') return 'staff-7';

  for (final s in seedStaff()) {
    if (s.email == user.email) return s.id;
  }
  return null;
});

/// Reactive provider that retrieves the Staff entity of the logged-in teacher
/// from the staff repository.
final currentStaffProvider = FutureProvider<Staff?>((ref) async {
  final staffId = ref.watch(currentStaffIdProvider);
  if (staffId == null) return null;
  final result = await ref.watch(staffRepositoryProvider).fetchStaff();
  return result.fold(
    (failure) => null,
    (list) => list.where((s) => s.id == staffId).firstOrNull,
  );
});