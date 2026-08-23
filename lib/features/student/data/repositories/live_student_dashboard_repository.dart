/// The student dashboard's KPIs, read from the same repositories the rest of
/// the student portal uses — the attendance register, the notice board and the
/// timetable.
///
/// It replaces a Phase-1 implementation that returned four constants: 94%
/// attendance, 4 unread notices, 5 classes today and "Mathematics · 08:00" as
/// the next class. Every student saw the same figures, none of which came from
/// the school, and they contradicted the very screens the tiles linked to.
///
/// No new data source: attendance comes from the attendance repository the
/// teacher marks into, notices from the shared notice board scoped to this
/// student, and the schedule from the timetable their class is on.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fpdart/fpdart.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/error/failure.dart';
import '../../../attendance/presentation/controllers/attendance_providers.dart';
import '../../../notices/presentation/controllers/notice_providers.dart';
import '../../../timetable/domain/entities/timetable_slot.dart';
import '../../../timetable/presentation/controllers/timetable_providers.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../domain/entities/student_dashboard_summary.dart';
import '../../domain/repositories/student_repository.dart';
import '../../presentation/controllers/student_providers.dart';

/// How many calendar days back the attendance percentage is averaged over.
const _attendanceWindowDays = 30;

class LiveStudentDashboardRepository implements StudentRepository {
  LiveStudentDashboardRepository(this._ref);

  final Ref _ref;

  @override
  Future<Either<Failure, StudentDashboardSummary>> dashboard() async {
    try {
      final studentId = _ref.read(currentStudentIdProvider);
      final me = await _ref.read(currentStudentProvider.future);
      final classId = me?.classId ?? '';

      final unread = await _unreadNotices();
      final schedule = await _todaysSchedule(classId);

      return Right(
        StudentDashboardSummary(
          attendancePct: await _attendancePct(
            studentId: studentId,
            classId: classId,
          ),
          // Overridden by StudentDashboardController from the finance challans
          // — the one place fee dues are computed.
          feesDue: 0,
          unreadNotices: unread,
          classesToday: schedule.total,
          nextClass: schedule.next,
        ),
      );
    } on Failure catch (failure) {
      return Left(failure);
    } catch (error) {
      return Left(UnknownFailure('Could not load your dashboard: $error'));
    }
  }

  /// The student's own attendance over the last [_attendanceWindowDays] school
  /// days. Days nobody marked are not counted — an unmarked register is missing
  /// data, not an absence.
  ///
  /// Returns 0 when there is nothing on file yet, which the tile shows as 0%
  /// rather than inventing a figure.
  Future<double> _attendancePct({
    required String studentId,
    required String classId,
  }) async {
    if (studentId.isEmpty || classId.isEmpty) return 0;
    final repo = _ref.read(attendanceRepositoryProvider);
    final today = dateOnly(DateTime.now());
    var present = 0;
    var marked = 0;
    for (var i = 0; i < _attendanceWindowDays; i++) {
      final day = today.subtract(Duration(days: i));
      if (day.weekday == DateTime.saturday || day.weekday == DateTime.sunday) {
        continue;
      }
      final roster = (await repo.rosterForClass(classId: classId, date: day))
          .getOrElse((_) => const []);
      final mine = roster.where((r) => r.studentId == studentId);
      if (mine.isEmpty || mine.first.status.isEmpty) continue;
      marked++;
      if (mine.first.status == AttendanceStatus.present ||
          mine.first.status == AttendanceStatus.late) {
        present++;
      }
    }
    if (marked == 0) return 0;
    return present / marked;
  }

  /// Notices addressed to this student that they have not opened. Reuses the
  /// board's own scoping provider, so the tile and the board always agree.
  Future<int> _unreadNotices() async {
    final visible = await _ref.read(studentVisibleNoticesProvider.future);
    // `markRead` records the auth id, not the roster id.
    final readerId = _ref.read(authControllerProvider).valueOrNull?.id ?? '';
    return visible.where((n) => !n.isReadBy(readerId) && !n.isExpired).length;
  }

  /// How many periods this student's class has today, and the next one still to
  /// come. Null when the day is over or the class is not on the timetable.
  Future<({int total, String? next})> _todaysSchedule(String classId) async {
    if (classId.isEmpty) return (total: 0, next: null);
    final slots = (await _ref
            .read(timetableRepositoryProvider)
            .slotsForClass(classId))
        .getOrElse((_) => const []);

    final weekday = DateTime.now().weekday;
    final today = [
      for (final s in slots)
        if (s.weekday == weekday) s,
    ]..sort((a, b) => a.startTime.compareTo(b.startTime));
    if (today.isEmpty) return (total: 0, next: null);

    final now = DateTime.now();
    final minutesNow = now.hour * 60 + now.minute;
    TimetableSlot? upcoming;
    for (final s in today) {
      if (_minutes(s.startTime) >= minutesNow) {
        upcoming = s;
        break;
      }
    }
    return (
      total: today.length,
      next: upcoming == null
          ? null
          : '${upcoming.subjectName} · ${upcoming.startTime}',
    );
  }

  /// "08:30" / "08:30:00" → minutes past midnight. Unparseable times sort last
  /// rather than throwing on a row somebody typed by hand.
  static int _minutes(String time) {
    final parts = time.split(':');
    final h = int.tryParse(parts.isEmpty ? '' : parts[0]);
    final m = parts.length > 1 ? int.tryParse(parts[1]) : 0;
    if (h == null) return 24 * 60;
    return h * 60 + (m ?? 0);
  }
}
