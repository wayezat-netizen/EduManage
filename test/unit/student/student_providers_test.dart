import 'package:edumanage/features/student/data/repositories/mock/in_memory_student_repository.dart';
import 'package:edumanage/features/student/presentation/controllers/student_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Student module', () {
    test('dashboard summary exposes hasDues', () async {
      final s = (await InMemoryStudentRepository().dashboard())
          .getOrElse((f) => throw StateError(f.message));
      expect(s.attendancePct, inInclusiveRange(0, 1));
      expect(s.hasDues, s.feesDue > 0);
    });

    test('studentFeeChallans returns only this student\'s challans', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final challans = await container.read(studentFeeChallansProvider.future);
      expect(challans, isNotEmpty);
      expect(
        challans.every((c) => c.studentId == demoStudentId),
        isTrue,
      );
    });
  });
}
