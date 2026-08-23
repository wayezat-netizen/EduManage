/// Shared timetable wiring + controller.
///
/// -- PHASE 1: [timetableRepositoryProvider] returns the in-memory mock.
/// -- PHASE 2: swap to a Supabase-backed impl.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/di/providers.dart';
import '../../../../core/config/app_config.dart';
import '../../data/repositories/mock/in_memory_timetable_repository.dart';
import '../../data/repositories/supabase_timetable_repository.dart';
import '../../domain/entities/timetable_slot.dart';
import '../../domain/repositories/timetable_repository.dart';

/// <-- PHASE-2 SWAP POINT (now active).
final timetableRepositoryProvider = Provider<TimetableRepository>((ref) {
  if (!AppConfig.isConfigured || !supabaseIsReady) {
    return InMemoryTimetableRepository();
  }
  return SupabaseTimetableRepository(ref.watch(supabaseClientProvider));
});

/// Which lookup the shared timetable screen performs.
enum TimetableScope { byClass, byTeacher }

/// The active scope. Defaults to byClass to preserve existing behavior for
/// any screen that doesn't explicitly set it (e.g. Admin/Student class view).
final timetableScopeProvider = StateProvider<TimetableScope>(
  (ref) => TimetableScope.byClass,
);

/// The class whose timetable is shown when scope is byClass.
///
/// Empty until a role wrapper or the admin picker sets it. It used to default
/// to the offline demo id `class-6a`, which matches no live section — so any
/// screen that reached the timetable before resolving its own class silently
/// showed that one instead.
final timetableClassProvider = StateProvider<String>((ref) => '');

/// The teacher (staffId) whose timetable is shown when scope is byTeacher.
final timetableTeacherProvider = StateProvider<String?>((ref) => null);

/// Slots for the active scope, reloaded reactively when scope/class/teacher
/// changes. One controller, one screen, works for every role.
class TimetableController extends AsyncNotifier<List<TimetableSlot>> {
  @override
  Future<List<TimetableSlot>> build() async {
    final scope = ref.watch(timetableScopeProvider);
    final repo = ref.watch(timetableRepositoryProvider);

    final result = switch (scope) {
      TimetableScope.byClass => await repo.slotsForClass(
          ref.watch(timetableClassProvider),
        ),
      TimetableScope.byTeacher => await repo.slotsForTeacher(
          ref.watch(timetableTeacherProvider) ?? '',
        ),
    };

    return result.getOrElse((failure) => throw failure);
  }
}

final timetableControllerProvider =
    AsyncNotifierProvider<TimetableController, List<TimetableSlot>>(
      TimetableController.new,
    );
