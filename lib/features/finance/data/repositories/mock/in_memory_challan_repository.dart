/// Phase-1 in-memory [ChallanRepository] — canned data, no backend. Lets the
/// Finance UI be built and demoed before Supabase tables/RLS are wired
/// (build_plan §8, Phase 1). Swapped for [ChallanRepositoryImpl] in Phase 2.
library;

import 'package:fpdart/fpdart.dart';

import '../../../../../core/constants/app_constants.dart';
import '../../../../../core/error/failure.dart';
import '../../../../../core/persistence/hive_boxes.dart';
import '../../../../../core/persistence/json_box_store.dart';
import '../../../domain/entities/fee_challan.dart';
import '../../../domain/entities/fee_plan.dart';
import '../../../domain/repositories/challan_repository.dart';
import '../../persistence/finance_json.dart';
import 'mock_finance_data.dart';

class InMemoryChallanRepository implements ChallanRepository {
  InMemoryChallanRepository()
    : _store = JsonBoxStore<FeeChallan>(
        HiveBoxes.challans,
        encode: challanToJson,
        decode: challanFromJson,
        idOf: (c) => c.id,
      ) {
    if (_store.isEmpty) {
      _challans = seedChallans();
      _store.putAll(_challans);
    } else {
      _challans = _store.readAll();
    }
  }

  final JsonBoxStore<FeeChallan> _store;
  late final List<FeeChallan> _challans;
  var _seq = 100;

  @override
  Future<Either<Failure, List<FeeChallan>>> fetchChallans() async =>
      Right(List.unmodifiable(_challans));

  @override
  Future<Either<Failure, FeeChallan>> markPaid(String challanId) async {
    final i = _challans.indexWhere((c) => c.id == challanId);
    if (i == -1) {
      return const Left(ServerFailure('Challan not found.'));
    }
    final updated = _challans[i].copyWith(
      status: FeeStatus.paid,
      paidDate: DateTime.now(),
    );
    _challans[i] = updated;
    await _store.put(updated);
    return Right(updated);
  }

  @override
  Future<Either<Failure, FeeChallan>> editChallan(FeeChallan challan) async {
    final i = _challans.indexWhere((c) => c.id == challan.id);
    if (i == -1) {
      return const Left(ServerFailure('Challan not found.'));
    }
    _challans[i] = challan;
    await _store.put(challan);
    return Right(challan);
  }

  @override
  Future<Either<Failure, List<FeeChallan>>> generateInstallmentChallans(
    FeePlan plan,
  ) async {
    final studentId = plan.studentId;
    final studentName = plan.studentName;
    if (studentId == null || studentName == null) {
      return const Left(
        ValidationFailure('Installment challans need a student fee plan.'),
      );
    }
    final count = (plan.installments ?? 1).clamp(1, 60);
    final total = plan.baseTotal;
    if (total <= 0) {
      return const Left(
        ValidationFailure('Fee plan total must be greater than zero.'),
      );
    }
    // Split evenly; the final installment absorbs any rounding remainder so the
    // sum of the challans equals the plan total to the paisa.
    final per = (total / count);
    final title = 'Fee Plan — ${plan.className}';

    // Idempotent re-issue: drop any prior installment challans for this student
    // + plan title before re-creating them.
    final removedIds = [
      for (final c in _challans)
        if (c.studentId == studentId &&
            c.title == title &&
            c.installmentNumber != null)
          c.id,
    ];
    _challans.removeWhere((c) => removedIds.contains(c.id));
    for (final id in removedIds) {
      await _store.delete(id);
    }

    final now = DateTime.now();
    final created = <FeeChallan>[];
    var running = 0.0;
    for (var n = 1; n <= count; n++) {
      _seq++;
      final amount = n == count
          ? double.parse((total - running).toStringAsFixed(2))
          : double.parse(per.toStringAsFixed(2));
      running += amount;
      created.add(
        FeeChallan(
          id: 'chal-$_seq',
          schoolId: plan.schoolId,
          studentId: studentId,
          studentName: studentName,
          className: plan.className,
          title: title,
          amount: amount,
          issueDate: now,
          dueDate: DateTime(now.year, now.month + n, now.day),
          status: FeeStatus.pending,
          challanNo: 'CH-${plan.id}-I$n',
          installmentNumber: n,
        ),
      );
    }
    _challans.addAll(created);
    await _store.putAll(created);
    return Right(created);
  }

  @override
  Future<Either<Failure, List<FeeChallan>>> generateForClass({
    required String className,
    required String title,
    required double amount,
    required DateTime dueDate,
  }) async {
    // Re-issue for every distinct student currently seen in the target class.
    final students = {
      for (final c in _challans)
        if (c.className == className) c.studentId: c.studentName,
    };
    if (students.isEmpty) {
      return const Left(ValidationFailure('No students found for that class.'));
    }
    final created = <FeeChallan>[];
    students.forEach((studentId, studentName) {
      _seq++;
      created.add(
        FeeChallan(
          id: 'chal-$_seq',
          schoolId: 'demo-school',
          studentId: studentId,
          studentName: studentName,
          className: className,
          title: title,
          amount: amount,
          issueDate: DateTime.now(),
          dueDate: dueDate,
          status: FeeStatus.pending,
        ),
      );
    });
    _challans.addAll(created);
    await _store.putAll(created);
    return Right(created);
  }
}
