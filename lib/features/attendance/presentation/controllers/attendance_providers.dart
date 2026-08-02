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
import 'package:fpdart/fpdart.dart' as fpdart;

import '../../../../app/di/providers.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/error/failure.dart';
import '../../data/datasources/attendance_remote_data_source.dart';
import '../../data/repositories/attendance_repository_impl.dart';
import '../../data/repositories/mock/in_memory_attendance_repository.dart';
import '../../domain/entities/class_info.dart';
import '../../domain/entities/student_attendance.dart';
import '../../domain/repositories/attendance_repository.dart';
import 'mark_attendance_controller.dart';

/// Today, normalized to a date (no time component).
DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

/// ⟵ PHASE-2 SWAP POINT (see library doc above).
final attendanceRepositoryProvider = Provider<AttendanceRepository>(
  (ref) => AppConfig.isConfigured
      ? AttendanceRepositoryImpl(
          AttendanceRemoteDataSource(ref.watch(supabaseClientProvider)),
        )
      : InMemoryAttendanceRepository(),
);

/// The class currently selected on the Mark Attendance screen (null = none).
final selectedClassProvider = StateProvider<String?>((ref) => null);

/// The date currently selected on the Mark Attendance screen.
final selectedDateProvider = StateProvider<DateTime>(
  (ref) => dateOnly(DateTime.now()),
);

/// Tracks the exact timestamp when attendance was last saved (classId_dateOrWeekly -> DateTime).
final lastSavedTimeProvider = StateProvider<Map<String, DateTime>>((ref) => {});

/// The classes the signed-in teacher may mark (drives the class picker).
final teacherClassesProvider = FutureProvider<List<ClassInfo>>((ref) async {
  final result = await ref.watch(attendanceRepositoryProvider).teacherClasses();
  return result.getOrElse((failure) => throw failure);
});

/// The curriculum/group currently selected on report/marking screens (e.g. SSC, HSSC,
/// Junior). Null means no filtering (show all).
final selectedGroupProvider = StateProvider<String?>((ref) => null);

class WeeklyAttendanceState {
  final Map<DateTime, List<StudentAttendance>> dailyRosters;
  WeeklyAttendanceState(this.dailyRosters);
}

class WeeklyAttendanceController extends AsyncNotifier<WeeklyAttendanceState> {
  @override
  Future<WeeklyAttendanceState> build() async {
    final classId = ref.watch(selectedClassProvider);
    final date = ref.watch(selectedDateProvider);
    if (classId == null) return WeeklyAttendanceState({});

    final monday = date.subtract(Duration(days: date.weekday - 1));
    final weekDays = List.generate(7, (index) => monday.add(Duration(days: index)));

    final rosters = <DateTime, List<StudentAttendance>>{};
    final repo = ref.watch(attendanceRepositoryProvider);

    for (final day in weekDays) {
      final res = await repo.rosterForClass(classId: classId, date: day);
      rosters[day] = res.getOrElse((_) => []);
    }

    return WeeklyAttendanceState(rosters);
  }

  void updateStatus(String studentId, DateTime date, String status) {
    final current = state.valueOrNull;
    if (current == null) return;

    final updatedRosters = Map<DateTime, List<StudentAttendance>>.from(current.dailyRosters);
    final dayRoster = updatedRosters[date];
    if (dayRoster != null) {
      updatedRosters[date] = [
        for (final e in dayRoster)
          if (e.studentId == studentId) e.copyWith(status: status) else e
      ];
    }
    state = AsyncData(WeeklyAttendanceState(updatedRosters));
  }

  Future<fpdart.Either<Failure, fpdart.Unit>> save() async {
    final classId = ref.read(selectedClassProvider);
    if (classId == null) {
      return const fpdart.Left(ValidationFailure('Select a class first.'));
    }
    final current = state.valueOrNull;
    if (current == null || current.dailyRosters.isEmpty) {
      return const fpdart.Left(ValidationFailure('Nothing to save.'));
    }

    final repo = ref.read(attendanceRepositoryProvider);
    for (final entry in current.dailyRosters.entries) {
      final res = await repo.saveAttendance(
        classId: classId,
        date: entry.key,
        entries: entry.value,
      );
      if (res.isLeft()) {
        return res;
      }
    }

    ref.invalidate(markAttendanceControllerProvider);
    return const fpdart.Right(fpdart.unit);
  }
}

final weeklyAttendanceControllerProvider =
    AsyncNotifierProvider<WeeklyAttendanceController, WeeklyAttendanceState>(
      WeeklyAttendanceController.new,
    );
