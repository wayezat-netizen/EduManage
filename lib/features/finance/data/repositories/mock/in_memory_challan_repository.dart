/// Phase-1 in-memory [ChallanRepository] — canned data, no backend. Lets the
/// Finance UI be built and demoed before Supabase tables/RLS are wired
/// (build_plan §8, Phase 1). Swapped for [ChallanRepositoryImpl] in Phase 2.
library;

import 'package:fpdart/fpdart.dart';

import '../../../../../core/constants/app_constants.dart';
import '../../../../../core/error/failure.dart';
import '../../../domain/entities/fee_challan.dart';
import '../../../domain/repositories/challan_repository.dart';
import 'mock_finance_data.dart';

class InMemoryChallanRepository implements ChallanRepository {
  InMemoryChallanRepository() : _challans = seedChallans();

  final List<FeeChallan> _challans;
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
    return Right(updated);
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
    return Right(created);
  }
}
