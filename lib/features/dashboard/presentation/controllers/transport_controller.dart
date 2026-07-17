/// In-memory transport routes/bus state for the admin "Transport — live
/// monitoring" feature. Mock-repository style — swap for a real
/// TransportRepository once that module exists.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

class TransportRoute {
  const TransportRoute({
    required this.id,
    required this.name,
    required this.driver,
    required this.capacity,
    required this.onTime,
    this.assignedStudents = const [],
  });

  final String id;
  final String name;
  final String driver;
  final int capacity;
  final bool onTime;
  final List<String> assignedStudents;

  TransportRoute copyWith({List<String>? assignedStudents}) => TransportRoute(
    id: id,
    name: name,
    driver: driver,
    capacity: capacity,
    onTime: onTime,
    assignedStudents: assignedStudents ?? this.assignedStudents,
  );
}

class TransportController extends Notifier<List<TransportRoute>> {
  @override
  List<TransportRoute> build() => [
    const TransportRoute(
      id: 'r1',
      name: 'Route 3 — Gulshan',
      driver: 'Imran Sheikh',
      capacity: 40,
      onTime: true,
      assignedStudents: ['Ali Hassan', 'Zoya Malik'],
    ),
    const TransportRoute(
      id: 'r2',
      name: 'Route 7 — Model Town',
      driver: 'Nasir Khan',
      capacity: 35,
      onTime: false,
      assignedStudents: ['Bilal Ahmed'],
    ),
    const TransportRoute(
      id: 'r3',
      name: 'Route 2 — Bahria Town',
      driver: 'Rashid Latif',
      capacity: 45,
      onTime: true,
      assignedStudents: ['Sara Khan', 'Hamza Tariq', 'Areeba Noor'],
    ),
  ];

  void addRoute({
    required String name,
    required String driver,
    required int capacity,
  }) {
    state = [
      ...state,
      TransportRoute(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        name: name,
        driver: driver,
        capacity: capacity,
        onTime: true,
      ),
    ];
  }

  void assignStudent({required String routeId, required String studentName}) {
    state = [
      for (final r in state)
        if (r.id == routeId && !r.assignedStudents.contains(studentName))
          r.copyWith(assignedStudents: [...r.assignedStudents, studentName])
        else
          r,
    ];
  }
}

final transportControllerProvider =
    NotifierProvider<TransportController, List<TransportRoute>>(
      TransportController.new,
    );
