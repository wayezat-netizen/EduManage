/// Resolves the currently logged-in AppUser to their Staff record.
/// Works for EVERY registered teacher:
///   1) staff.profileId == auth user id  (asli Supabase link)
///   2) fallback: email match            (manually added / mock data)
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../domain/entities/staff.dart';
import 'staff_providers.dart';

final currentStaffProvider = FutureProvider<Staff?>((ref) async {
  final user = ref.watch(authControllerProvider).valueOrNull;
  if (user == null) return null;

  final result = await ref.watch(staffRepositoryProvider).fetchStaff();
  return result.fold(
    (_) => null,
    (list) {
      final byProfile = list.where((s) => s.profileId == user.id).firstOrNull;
      if (byProfile != null) return byProfile;

      final email = user.email.toLowerCase();
      return list
          .where((s) => (s.email ?? '').toLowerCase() == email)
          .firstOrNull;
    },
  );
});

/// staffId of the logged-in teacher (null until resolved / not a staff member).
final currentStaffIdProvider = Provider<String?>((ref) {
  return ref.watch(currentStaffProvider).valueOrNull?.id;
});