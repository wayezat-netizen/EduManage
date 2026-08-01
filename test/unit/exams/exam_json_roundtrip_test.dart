import 'package:edumanage/features/exams/data/persistence/exam_json.dart';
import 'package:edumanage/features/exams/data/repositories/mock/mock_exam_data.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('every seeded exam survives a JSON round-trip unchanged', () {
    for (final exam in seedExams()) {
      final restored = examFromJson(examToJson(exam));
      expect(restored, exam, reason: 'exam ${exam.id} did not round-trip');
    }
  });

  test('every seeded mark survives a JSON round-trip unchanged', () {
    for (final mark in seedMarks()) {
      expect(markFromJson(markToJson(mark)), mark);
    }
  });
}
