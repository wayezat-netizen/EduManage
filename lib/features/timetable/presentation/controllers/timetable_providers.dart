/// Shared timetable wiring + controller.
///
/// ── PHASE 1: [timetableRepositoryProvider] returns the in-memory mock.
/// ── PHASE 2: swap to a Supabase-backed impl.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repositories/mock/in_memory_timetable_repository.dart';
import '../../domain/entities/timetable_slot.dart';
import '../../domain/repositories/timetable_repository.dart';

/// ⟵ PHASE-2 SWAP POINT.
final timetableRepositoryProvider = Provider<TimetableRepository>(
  (ref) => InMemoryTimetableRepository(),
);

/// The class whose timetable is shown. Role screens set this (a student to
/// their own class, a teacher to a selected class). Defaults to the demo class.
final timetableClassProvider = StateProvider<String>((ref) => 'cls-6a');

/// Slots for the selected class, reloaded reactively when it changes.
class TimetableController extends AsyncNotifier<List<TimetableSlot>> {
  @override
  Future<List<TimetableSlot>> build() async {
    final classId = ref.watch(timetableClassProvider);
    final result = await ref
        .watch(timetableRepositoryProvider)
        .slotsForClass(classId);
    return result.getOrElse((failure) => throw failure);
  }
}

final timetableControllerProvider =
    AsyncNotifierProvider<TimetableController, List<TimetableSlot>>(
      TimetableController.new,
    );
