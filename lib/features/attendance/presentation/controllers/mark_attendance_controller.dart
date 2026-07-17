/// Controller for the Mark Attendance screen. The roster reloads reactively
/// whenever the selected class or date changes; per-student status changes are
/// applied optimistically to local state, and [save] bulk-persists them.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fpdart/fpdart.dart';

import '../../../../core/error/failure.dart';
import '../../domain/entities/student_attendance.dart';
import 'attendance_providers.dart';

class MarkAttendanceController extends AsyncNotifier<List<StudentAttendance>> {
  @override
  Future<List<StudentAttendance>> build() async {
    final classId = ref.watch(selectedClassProvider);
    final date = ref.watch(selectedDateProvider);
    if (classId == null) return const [];
    final result = await ref
        .watch(attendanceRepositoryProvider)
        .rosterForClass(classId: classId, date: date);
    return result.getOrElse((failure) => throw failure);
  }

  /// Optimistically set one student's status without a round-trip.
  void setStatus(String studentId, String status) {
    final current = state.valueOrNull;
    if (current == null) return;
    state = AsyncData([
      for (final e in current)
        if (e.studentId == studentId) e.copyWith(status: status) else e,
    ]);
  }

  /// Optimistically set one student's free-text remarks (audit §6).
  void setRemarks(String studentId, String remarks) {
    final current = state.valueOrNull;
    if (current == null) return;
    state = AsyncData([
      for (final e in current)
        if (e.studentId == studentId)
          e.copyWith(remarks: remarks.trim().isEmpty ? null : remarks.trim())
        else
          e,
    ]);
  }

  /// Set every student in the roster to [status] (e.g. "Mark all present").
  void markAll(String status) {
    final current = state.valueOrNull;
    if (current == null) return;
    state = AsyncData([for (final e in current) e.copyWith(status: status)]);
  }

  /// Persist the current roster for the selected class + date.
  Future<Either<Failure, Unit>> save() async {
    final classId = ref.read(selectedClassProvider);
    if (classId == null) {
      return const Left(ValidationFailure('Select a class first.'));
    }
    final entries = state.valueOrNull ?? const [];
    if (entries.isEmpty) {
      return const Left(ValidationFailure('Nothing to save.'));
    }
    return ref
        .read(attendanceRepositoryProvider)
        .saveAttendance(
          classId: classId,
          date: ref.read(selectedDateProvider),
          entries: entries,
        );
  }
}

final markAttendanceControllerProvider =
    AsyncNotifierProvider<MarkAttendanceController, List<StudentAttendance>>(
      MarkAttendanceController.new,
    );
