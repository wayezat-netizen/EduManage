/// Supabase-backed [FinanceDirectoryRepository] — reads the real `sections`
/// (not just `classes`) and `students` tables. A "class" in the finance
/// pickers means a SECTION (e.g. "6-A", "6-B") rather than a whole grade,
/// because each grade here is split into a Boys section and a Girls
/// section — picking by grade alone would mix them in one challan batch.
library;

import 'package:fpdart/fpdart.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../../core/error/failure.dart';
import '../../../domain/entities/finance_refs.dart';
import '../../../domain/repositories/finance_directory_repository.dart';

class SupabaseFinanceDirectoryRepository implements FinanceDirectoryRepository {
  SupabaseFinanceDirectoryRepository(this._client);
  final SupabaseClient _client;

  @override
  Future<Either<Failure, List<ClassRef>>> fetchClasses() async {
    try {
      // Sections, not top-level classes — each section (6-A, 6-B, ...) is
      // single-gender, so this is the granularity challans must be
      // generated at.
      final rows = await _client
          .from('sections')
          .select('id, name')
          .not('class_id', 'is', null)
          .order('name');
      final sections = rows
          .map<ClassRef>((r) => ClassRef(id: r['id'], name: r['name']))
          .toList();
      return Right(sections);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<StudentRef>>> fetchStudents() async {
    try {
      final rows = await _client
          .from('students')
          .select('id, full_name, sections(name)');
      final students = rows.map<StudentRef>((r) {
        final section = r['sections'] as Map<String, dynamic>?;
        return StudentRef(
          id: r['id'],
          name: r['full_name'] ?? '',
          className: section?['name'] ?? '',
        );
      }).toList();
      return Right(students);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }
}