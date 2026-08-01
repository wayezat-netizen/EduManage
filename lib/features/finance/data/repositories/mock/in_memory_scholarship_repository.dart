/// Phase-1 in-memory [ScholarshipRepository] — canned data, no backend.
library;

import 'package:fpdart/fpdart.dart';

import '../../../../../core/error/failure.dart';
import '../../../../../core/persistence/hive_boxes.dart';
import '../../../../../core/persistence/id_sequence.dart';
import '../../../../../core/persistence/json_box_store.dart';
import '../../../domain/entities/scholarship.dart';
import '../../../domain/repositories/scholarship_repository.dart';
import '../../persistence/finance_json.dart';
import 'mock_finance_data.dart';

class InMemoryScholarshipRepository implements ScholarshipRepository {
  InMemoryScholarshipRepository()
    : _store = JsonBoxStore<Scholarship>(
        HiveBoxes.scholarships,
        encode: scholarshipToJson,
        decode: scholarshipFromJson,
        idOf: (s) => s.id,
      ) {
    if (_store.isEmpty) {
      _items = seedScholarships();
      _store.putAll(_items);
    } else {
      _items = _store.readAll();
    }
    // Resume past the ids already on disk — see [highestSequence].
    _seq = highestSequence(_items.map((s) => s.id), 'sch-', floor: 100);
  }

  final JsonBoxStore<Scholarship> _store;
  late final List<Scholarship> _items;
  late int _seq;

  @override
  Future<Either<Failure, List<Scholarship>>> fetchScholarships() async =>
      Right(List.unmodifiable(_items));

  @override
  Future<Either<Failure, Scholarship>> award(Scholarship scholarship) async {
    final saved = scholarship.id.isEmpty
        ? scholarship.copyWith(id: 'sch-${++_seq}')
        : scholarship;
    _items.add(saved);
    await _store.put(saved);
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
    await _store.put(updated);
    return Right(updated);
  }
}
