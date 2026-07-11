/// Domain entities — transport routes and their per-student assignments.
///
/// The audit (§B.7, Part-E decision 5) confirms the reference site has **no**
/// transport module at all, so this is a clean-slate minimal design: a route
/// (name, vehicle/driver, capacity, monthly fee) plus a student→route
/// assignment. Deliberately no stops/GPS/scheduling — out of scope for the
/// finance slice.
///
/// Pure Dart: no Flutter, no Supabase.
library;

import 'package:freezed_annotation/freezed_annotation.dart';

part 'transport_route.freezed.dart';

@freezed
class TransportRoute with _$TransportRoute {
  const factory TransportRoute({
    required String id,
    required String schoolId,
    required String name,
    required String vehicle,
    required String driverName,
    required int capacity,
    required double monthlyFee,
  }) = _TransportRoute;
}

@freezed
class TransportAssignment with _$TransportAssignment {
  const factory TransportAssignment({
    required String id,
    required String routeId,
    required String studentId,
    required String studentName,
    required String className,
  }) = _TransportAssignment;
}
