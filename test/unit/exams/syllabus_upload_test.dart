// The syllabus flow: pick a PDF → store it → the record points at it → the
// bytes come back for opening. Offline the store is in memory; live it is
// Supabase Storage + `syllabus_documents` (same contract, see
// SupabaseSyllabusRepository).

import 'dart:typed_data';

import 'package:edumanage/features/exams/data/repositories/mock/in_memory_exam_extras.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/hive_test_env.dart';

void main() {
  // The syllabus record itself is Hive-backed now, so the box must be open.
  useHiveTestBoxes();

  final bytes = Uint8List.fromList([37, 80, 68, 70]); // %PDF

  test('an uploaded PDF is recorded and reads back', () async {
    final repo = InMemoryJuniorEnrichmentRepository();
    await repo.addSyllabus(
      classId: 'g-ece-1',
      className: 'ECE I (Girls)',
      fileName: 'term-1.pdf',
      fileBytes: bytes,
    );

    final docs = await repo.fetchSyllabus();
    final doc = docs.firstWhere((d) => d.fileName == 'term-1.pdf');
    // No title or subject is asked for — the file names the entry.
    expect(doc.title, 'term-1.pdf');
    expect(doc.subjectName, isNull);
    expect(doc.className, 'ECE I (Girls)');
    expect(doc.filePath, isNotEmpty);
    expect(await repo.readSyllabus(doc), bytes);
  });

  test('an entry with no stored file reports it instead of failing blankly',
      () async {
    final repo = InMemoryJuniorEnrichmentRepository();
    await repo.addSyllabus(
      classId: 'g-ece-1',
      className: 'ECE I (Girls)',
      fileName: 'a.pdf',
      fileBytes: bytes,
    );
    final doc = (await repo.fetchSyllabus()).first.copyWith(id: 'missing');
    expect(() => repo.readSyllabus(doc), throwsA(isA<StateError>()));
  });
}
