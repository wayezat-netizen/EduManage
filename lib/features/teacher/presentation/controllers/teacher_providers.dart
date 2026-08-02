library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repositories/supabase_teacher_repository.dart';
import '../../domain/repositories/teacher_repository.dart';

final teacherRepositoryProvider = Provider<TeacherRepository>(
  (ref) => SupabaseTeacherRepository(ref),
);