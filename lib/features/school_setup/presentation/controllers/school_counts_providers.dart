/// Real row counts read straight from the school database, for the stat cards
/// on the admin Sections / Classes / Subjects / Students pages (Tasks.md §3).
///
/// Each page keeps its own list source; only the headline numbers come from
/// here. [schoolCountsProvider] resolves to `null` when the database is not the
/// live source (offline / not signed in), and every page then falls back to
/// counting the rows it already has — so nothing changes offline.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../app/di/providers.dart';
import '../../../students/presentation/controllers/student_providers.dart';

class SchoolCounts {
  const SchoolCounts({
    required this.students,
    required this.sections,
    required this.classes,
    required this.subjects,
  });

  final int students;
  final int sections;
  final int classes;
  final int subjects;
}

final schoolCountsProvider = FutureProvider<SchoolCounts?>((ref) async {
  if (!await ref.watch(studentsAreRemoteProvider.future)) return null;
  final client = ref.watch(supabaseClientProvider);

  Future<int> countOf(String table, {bool activeOnly = false}) async {
    var query = client.from(table).select('id').isFilter('deleted_at', null);
    if (activeOnly) query = query.eq('status', 'active');
    final response = await query.count(CountOption.exact);
    return response.count;
  }

  final counts = await Future.wait([
    countOf('students', activeOnly: true),
    countOf('sections'),
    countOf('classes'),
    countOf('subjects'),
  ]);
  return SchoolCounts(
    students: counts[0],
    sections: counts[1],
    classes: counts[2],
    subjects: counts[3],
  );
});
