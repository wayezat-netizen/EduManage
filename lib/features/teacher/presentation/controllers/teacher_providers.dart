/// Teacher module dependency wiring.
///
/// ── PHASE 1 (current): [teacherRepositoryProvider] returns the in-memory mock.
/// ── PHASE 2: swap it to the Supabase-backed impl (aggregating attendance /
/// subjects / class_sections). The presentation layer depends only on the
/// domain interface, so nothing else changes.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repositories/mock/in_memory_teacher_repository.dart';
import '../../domain/repositories/teacher_repository.dart';

/// ⟵ PHASE-2 SWAP POINT (see library doc above).
final teacherRepositoryProvider = Provider<TeacherRepository>(
  (ref) => InMemoryTeacherRepository(),
);
