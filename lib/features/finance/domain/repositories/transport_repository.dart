/// Repository interface (domain layer) for transport routes and their
/// student assignments. Clean-slate module — no reference pattern exists
/// (audit Part-E decision 5).
library;

import 'package:fpdart/fpdart.dart';

import '../../../../core/error/failure.dart';
import '../entities/transport_route.dart';

abstract class TransportRepository {
  /// All routes for the school.
  Future<Either<Failure, List<TransportRoute>>> fetchRoutes();

  /// Create or update a route (keyed by [TransportRoute.id]).
  Future<Either<Failure, TransportRoute>> saveRoute(TransportRoute route);

  /// Remove a route and its assignments.
  Future<Either<Failure, Unit>> deleteRoute(String id);

  /// Students assigned to a given route.
  Future<Either<Failure, List<TransportAssignment>>> fetchAssignments(
    String routeId,
  );

  /// Assign a student to a route.
  Future<Either<Failure, TransportAssignment>> assign(
    TransportAssignment assignment,
  );

  /// Remove a student assignment.
  Future<Either<Failure, Unit>> unassign(String assignmentId);
}
