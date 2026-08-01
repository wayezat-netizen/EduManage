import 'package:edumanage/core/constants/app_constants.dart';
import 'package:edumanage/features/attendance/data/repositories/mock/mock_attendance_data.dart'
    as roster;
import 'package:edumanage/features/finance/data/repositories/mock/in_memory_challan_repository.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/hive_test_env.dart';

void main() {
  useHiveTestBoxes();

  group('InMemoryChallanRepository', () {
    test('fetchChallans returns the seeded rows', () async {
      final repo = InMemoryChallanRepository();
      final result = await repo.fetchChallans();
      final list = result.getOrElse((_) => []);
      expect(list, isNotEmpty);
    });

    test('markPaid flips status to paid and stamps paidDate', () async {
      final repo = InMemoryChallanRepository();
      final unpaid = (await repo.fetchChallans())
          .getOrElse((_) => [])
          .firstWhere((c) => c.status != FeeStatus.paid);

      final updated = (await repo.markPaid(unpaid.id)).getOrElse(
        (f) => throw StateError('markPaid failed: ${f.message}'),
      );

      expect(updated.status, FeeStatus.paid);
      expect(updated.paidDate, isNotNull);

      // Persisted in the list.
      final reloaded = (await repo.fetchChallans())
          .getOrElse((_) => [])
          .firstWhere((c) => c.id == unpaid.id);
      expect(reloaded.status, FeeStatus.paid);
    });

    test('markPaid on a missing id returns a Failure', () async {
      final repo = InMemoryChallanRepository();
      final result = await repo.markPaid('does-not-exist');
      expect(result.isLeft(), isTrue);
    });

    test('generateForClass issues one pending challan per distinct student', () async {
      final repo = InMemoryChallanRepository();
      final before = (await repo.fetchChallans()).getOrElse((_) => []);
      // Taken from the seed rather than hardcoded: class names come from the
      // shared roster now, so a literal here breaks whenever a class is renamed.
      final targetClass = before.first.className;
      final alreadyBilled = before
          .where((c) => c.className == targetClass)
          .map((c) => c.studentId)
          .toSet();
      // The recipients are every student the shared roster puts in this class.
      final enrolled = <String>{
        for (final cls in roster.seedClasses)
          if (cls.name == targetClass)
            for (final s in roster.seedRosters()[cls.id] ?? const [])
              s.studentId,
      };

      final created = (await repo.generateForClass(
        className: targetClass,
        title: 'Tuition Fee — August',
        amount: 9000,
        dueDate: DateTime.now().add(const Duration(days: 20)),
      )).getOrElse((f) => throw StateError(f.message));

      final billed = created.map((c) => c.studentId).toSet();
      expect(billed, equals(enrolled));
      // Regression: recipients used to be derived from the EXISTING challans,
      // so a student in the class who had never been billed was skipped.
      expect(
        billed.containsAll(alreadyBilled),
        isTrue,
        reason: 'previously-billed students must still be included',
      );
      expect(created.length, billed.length, reason: 'one challan per student');
      expect(created.every((c) => c.status == FeeStatus.pending), isTrue);
      expect(created.every((c) => c.amount == 9000), isTrue);
    });

    test('generateForClass for an unknown class returns a Failure', () async {
      final repo = InMemoryChallanRepository();
      final result = await repo.generateForClass(
        className: 'No Such Class',
        title: 'x',
        amount: 100,
        dueDate: DateTime.now(),
      );
      expect(result.isLeft(), isTrue);
    });
  });
}
