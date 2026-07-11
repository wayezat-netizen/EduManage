/// Phase-1 in-memory [TransportRepository] — canned routes + assignments.
library;

import 'package:fpdart/fpdart.dart';

import '../../../../../core/error/failure.dart';
import '../../../domain/entities/transport_route.dart';
import '../../../domain/repositories/transport_repository.dart';
import 'mock_finance_data.dart';

class InMemoryTransportRepository implements TransportRepository {
  InMemoryTransportRepository()
      : _routes = seedTransportRoutes().toList(),
        _assignments = seedTransportAssignments().toList();

  final List<TransportRoute> _routes;
  final List<TransportAssignment> _assignments;
  var _seq = 100;

  @override
  Future<Either<Failure, List<TransportRoute>>> fetchRoutes() async =>
      Right(List.unmodifiable(_routes));

  @override
  Future<Either<Failure, TransportRoute>> saveRoute(TransportRoute route) async {
    final saved =
        route.id.isEmpty ? route.copyWith(id: 'rt-${++_seq}') : route;
    final i = _routes.indexWhere((r) => r.id == saved.id);
    if (i == -1) {
      _routes.add(saved);
    } else {
      _routes[i] = saved;
    }
    return Right(saved);
  }

  @override
  Future<Either<Failure, Unit>> deleteRoute(String id) async {
    _routes.removeWhere((r) => r.id == id);
    _assignments.removeWhere((a) => a.routeId == id);
    return const Right(unit);
  }

  @override
  Future<Either<Failure, List<TransportAssignment>>> fetchAssignments(
    String routeId,
  ) async =>
      Right(
        List.unmodifiable(
          _assignments.where((a) => a.routeId == routeId),
        ),
      );

  @override
  Future<Either<Failure, TransportAssignment>> assign(
    TransportAssignment assignment,
  ) async {
    // Guard against double-booking a student on the same route.
    final exists = _assignments.any(
      (a) =>
          a.routeId == assignment.routeId &&
          a.studentId == assignment.studentId,
    );
    if (exists) {
      return const Left(
        ValidationFailure('Student is already on this route.'),
      );
    }
    final saved = assignment.id.isEmpty
        ? assignment.copyWith(id: 'asg-${++_seq}')
        : assignment;
    _assignments.add(saved);
    return Right(saved);
  }

  @override
  Future<Either<Failure, Unit>> unassign(String assignmentId) async {
    _assignments.removeWhere((a) => a.id == assignmentId);
    return const Right(unit);
  }
}
