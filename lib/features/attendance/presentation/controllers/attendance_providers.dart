/// Attendance dependency wiring + selection state.
///
/// ── PHASE 1 (current): [attendanceRepositoryProvider] returns the in-memory
/// mock so the Mark Attendance flow works without a backend.
/// ── PHASE 2: swap that one provider to the Supabase-backed impl:
///
/// ```dart
/// final attendanceRepositoryProvider = Provider<AttendanceRepository>(
///   (ref) => AttendanceRepositoryImpl(
///     AttendanceRemoteDataSource(ref.watch(supabaseClientProvider)),
///   ),
/// );
/// ```
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repositories/mock/in_memory_attendance_repository.dart';
import '../../domain/entities/class_info.dart';
import '../../domain/repositories/attendance_repository.dart';

/// Today, normalized to a date (no time component).
DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

/// ⟵ PHASE-2 SWAP POINT (see library doc above).
final attendanceRepositoryProvider = Provider<AttendanceRepository>(
  (ref) => InMemoryAttendanceRepository(),
);

/// The class currently selected on the Mark Attendance screen (null = none).
final selectedClassProvider = StateProvider<String?>((ref) => null);

/// The date currently selected on the Mark Attendance screen.
final selectedDateProvider = StateProvider<DateTime>(
  (ref) => dateOnly(DateTime.now()),
);

/// The classes the signed-in teacher may mark (drives the class picker).
final teacherClassesProvider = FutureProvider<List<ClassInfo>>((ref) async {
  final result = await ref.watch(attendanceRepositoryProvider).teacherClasses();
  return result.getOrElse((failure) => throw failure);
});
