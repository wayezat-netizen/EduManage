/// Phase-1 in-memory [ScholarshipRepository] — canned data, no backend.
library;

import 'package:fpdart/fpdart.dart';

import '../../../../../core/error/failure.dart';
import '../../../domain/entities/scholarship.dart';
import '../../../domain/repositories/scholarship_repository.dart';
import 'mock_finance_data.dart';

class InMemoryScholarshipRepository implements ScholarshipRepository {
  InMemoryScholarshipRepository() : _items = seedScholarships();

  final List<Scholarship> _items;
  var _seq = 100;

  @override
  Future<Either<Failure, List<Scholarship>>> fetchScholarships() async =>
      Right(List.unmodifiable(_items));

  @override
  Future<Either<Failure, Scholarship>> award(Scholarship scholarship) async {
    final saved = scholarship.id.isEmpty
        ? scholarship.copyWith(id: 'sch-${++_seq}')
        : scholarship;
    _items.add(saved);
    return Right(saved);
  }

  @override
  Future<Either<Failure, Scholarship>> updateStatus(
    String id,
    String status,
  ) async {
    final i = _items.indexWhere((s) => s.id == id);
    if (i == -1) {
      return const Left(ServerFailure('Scholarship not found.'));
    }
    final updated = _items[i].copyWith(status: status);
    _items[i] = updated;
    return Right(updated);
  }
}
