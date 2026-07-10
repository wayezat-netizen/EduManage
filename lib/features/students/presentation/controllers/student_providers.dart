import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../data/repositories/supabase/supabase_student_repository.dart';
import '../../domain/entities/student.dart';
import '../../domain/repositories/student_repository.dart';

final studentRepositoryProvider = Provider<StudentRepository>((ref) {
  return SupabaseStudentRepository(Supabase.instance.client);
});

final studentsProvider = FutureProvider.autoDispose<List<Student>>((ref) async {
  final repo = ref.watch(studentRepositoryProvider);
  return repo.getStudents();
});

final classesListProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  final rows = await Supabase.instance.client.from('classes').select('id, name').order('name');
  return (rows as List<dynamic>).cast<Map<String, dynamic>>();
});

final sectionsListProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  final rows = await Supabase.instance.client.from('sections').select('id, name').order('name');
  return (rows as List<dynamic>).cast<Map<String, dynamic>>();
});
// ── ADD to student_providers.dart (below existing providers) ──

/// All sections (O Level, Middle, HSSC, SSC, A Level).
final sectionsProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  final rows = await Supabase.instance.client.from('sections').select('id, name').order('name');
  return (rows as List<dynamic>).cast<Map<String, dynamic>>();
});

/// Classes belonging to one section, each annotated with a live student count.
final classesForSectionProvider =
    FutureProvider.autoDispose.family<List<Map<String, dynamic>>, String>((ref, sectionId) async {
  final client = Supabase.instance.client;
  final classRows = await client
      .from('classes')
      .select('id, name')
      .eq('section_id', sectionId)
      .order('name');
  final classes = (classRows as List<dynamic>).cast<Map<String, dynamic>>();

  final result = <Map<String, dynamic>>[];
  for (final c in classes) {
    final studentRows = await client
        .from('students')
        .select('id')
        .eq('class_id', c['id']); 
    result.add({...c, 'count': (studentRows as List).length});
  }
  return result;
});

/// Roster for one class (Sr#, Name, Roll No, Father Name via guardianName, status).
final classRosterProvider =
    FutureProvider.autoDispose.family<List<Student>, String>((ref, classId) async {
  final repo = ref.watch(studentRepositoryProvider);
  final all = await repo.getStudents();
  return all.where((s) => s.classId == classId).toList();
});

