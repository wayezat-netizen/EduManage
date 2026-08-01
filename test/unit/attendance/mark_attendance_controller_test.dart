import 'package:edumanage/core/constants/app_constants.dart';
import 'package:edumanage/features/attendance/presentation/controllers/attendance_providers.dart';
import 'package:edumanage/features/attendance/presentation/controllers/mark_attendance_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/hive_test_env.dart';

void main() {
  // The attendance repository behind this controller is now Hive-backed.
  useHiveTestBoxes();

  group('MarkAttendanceController', () {
    late ProviderContainer container;

    setUp(() {
      container = ProviderContainer();
      addTearDown(container.dispose);
    });

    test('roster is empty until a class is selected', () async {
      final roster =
          await container.read(markAttendanceControllerProvider.future);
      expect(roster, isEmpty);
    });

    test('selecting a class loads its roster reactively', () async {
      container.read(selectedClassProvider.notifier).state = 'g-class-6';
      final roster =
          await container.read(markAttendanceControllerProvider.future);
      expect(roster, isNotEmpty);
      expect(roster.every((s) => s.status == AttendanceStatus.present), isTrue);
    });

    test('markAll and setStatus mutate local state optimistically', () async {
      container.read(selectedClassProvider.notifier).state = 'g-class-6';
      await container.read(markAttendanceControllerProvider.future);
      final notifier =
          container.read(markAttendanceControllerProvider.notifier);

      notifier.markAll(AttendanceStatus.absent);
      var state = container.read(markAttendanceControllerProvider).value!;
      expect(state.every((s) => s.status == AttendanceStatus.absent), isTrue);

      notifier.setStatus(state.first.studentId, AttendanceStatus.present);
      state = container.read(markAttendanceControllerProvider).value!;
      expect(state.first.status, AttendanceStatus.present);
      expect(state[1].status, AttendanceStatus.absent);
    });

    test('save persists the current roster', () async {
      container.read(selectedClassProvider.notifier).state = 'g-class-6';
      await container.read(markAttendanceControllerProvider.future);
      final notifier =
          container.read(markAttendanceControllerProvider.notifier);
      notifier.markAll(AttendanceStatus.leave);

      final result = await notifier.save();
      expect(result.isRight(), isTrue);
    });

    test('save without a selected class returns a Failure', () async {
      final result =
          await container.read(markAttendanceControllerProvider.notifier).save();
      expect(result.isLeft(), isTrue);
    });
  });
}
