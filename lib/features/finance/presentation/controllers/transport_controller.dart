/// Controller for the Transport screen. Holds every route plus its assigned
/// students in one [TransportBoard] so the screen can render routes and their
/// rosters without a second async layer. Route + assignment writes both refresh
/// the board.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/transport_route.dart';
import 'finance_providers.dart';

/// The Transport screen's whole state: routes + assignments keyed by route id.
class TransportBoard {
  const TransportBoard({required this.routes, required this.assignments});

  final List<TransportRoute> routes;
  final Map<String, List<TransportAssignment>> assignments;

  List<TransportAssignment> forRoute(String routeId) =>
      assignments[routeId] ?? const [];
}

class TransportController extends AsyncNotifier<TransportBoard> {
  @override
  Future<TransportBoard> build() => _load();

  Future<TransportBoard> _load() async {
    final repo = ref.read(transportRepositoryProvider);
    final routes = (await repo.fetchRoutes()).getOrElse((f) => throw f);
    final assignments = <String, List<TransportAssignment>>{};
    for (final route in routes) {
      assignments[route.id] = (await repo.fetchAssignments(
        route.id,
      )).getOrElse((f) => throw f);
    }
    return TransportBoard(routes: routes, assignments: assignments);
  }

  Future<void> saveRoute(TransportRoute route) async {
    await ref.read(transportRepositoryProvider).saveRoute(route);
    await _refresh();
  }

  Future<void> deleteRoute(String id) async {
    await ref.read(transportRepositoryProvider).deleteRoute(id);
    await _refresh();
  }

  Future<void> assign(TransportAssignment assignment) async {
    await ref.read(transportRepositoryProvider).assign(assignment);
    await _refresh();
  }

  Future<void> unassign(String assignmentId) async {
    await ref.read(transportRepositoryProvider).unassign(assignmentId);
    await _refresh();
  }

  Future<void> _refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(_load);
  }
}

final transportControllerProvider =
    AsyncNotifierProvider<TransportController, TransportBoard>(
      TransportController.new,
    );
