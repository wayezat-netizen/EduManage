/// Teachers/Staff module dependency wiring.
///
/// ── PHASE 1 (current): [staffRepositoryProvider] returns the in-memory mock.
/// ── PHASE 2: swap to [StaffRepositoryImpl] (Supabase). The presentation layer
/// depends only on the domain interface, so nothing else changes.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repositories/mock/in_memory_staff_repository.dart';
import '../../domain/repositories/staff_repository.dart';

/// ⟵ PHASE-2 SWAP POINT (see library doc above).
///
/// ```dart
/// // Phase 2:
/// final ds = StaffRemoteDataSource(ref.watch(supabaseClientProvider));
/// final asg = TeacherAssignmentRemoteDataSource(ref.watch(supabaseClientProvider));
/// return StaffRepositoryImpl(ds, asg);
/// ```
final staffRepositoryProvider = Provider<StaffRepository>(
  (ref) => InMemoryStaffRepository(),
);
