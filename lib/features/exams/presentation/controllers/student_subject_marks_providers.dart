import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../testing/domain/entities/test_submission.dart';
import '../../../testing/presentation/controllers/test_submission_providers.dart';
import '../../domain/entities/exam.dart';
import '../../domain/entities/exam_result.dart';
import 'exam_providers.dart';

class SubjectExamMark {
  const SubjectExamMark({
    required this.examName,
    required this.termName,
    this.obtained,
    required this.maxMarks,
    this.curriculumType = CurriculumType.middle,
  });
  final String examName;
  final String termName;
  final double? obtained;
  final double maxMarks;
  final String curriculumType;
  bool get isEntered => obtained != null;
  double get percent => (isEntered && maxMarks > 0) ? (obtained! / maxMarks * 100) : 0;
}

class SubjectMarksBundle {
  const SubjectMarksBundle({required this.subjectName, required this.examMarks, required this.assignmentMarks});
  final String subjectName;
  final List<SubjectExamMark> examMarks;
  final List<SubjectExamMark> assignmentMarks;
}

final studentAllSubjectMarksProvider = FutureProvider.autoDispose
    .family<List<SubjectMarksBundle>, String>((ref, studentId) async {
  final examRepo = ref.watch(examRepositoryProvider);
  const curricula = [CurriculumType.junior, CurriculumType.middle, CurriculumType.board, CurriculumType.cambridge];

  final matchingResults = <(Exam, StudentExamResult)>[];
  for (final curriculum in curricula) {
    final examsRes = await examRepo.fetchExams(curriculum);
    final exams = examsRes.getOrElse((_) => const []);
    for (final exam in exams) {
      final results = await ref.watch(examResultsProvider(exam).future);
      for (final r in results) {
        if (r.studentId == studentId) matchingResults.add((exam, r));
      }
    }
  }

  final bySubject = <String, List<SubjectExamMark>>{};
  for (final (exam, result) in matchingResults) {
    for (final score in result.scores) {
      (bySubject[score.subjectName] ??= []).add(
        SubjectExamMark(
          examName: exam.name,
          termName: exam.termName,
          obtained: score.obtained,
          maxMarks: score.maxMarks,
          curriculumType: score.curriculumType,
        ),
      );
    }
  }

  final subsRes = await ref.watch(testSubmissionRepositoryProvider).fetchForStudent(studentId);
  final submissions = subsRes.getOrElse((_) => const <TestSubmission>[]);
  final byAssignment = <String, List<SubjectExamMark>>{};
  for (final s in submissions.where((s) => s.status == 'graded')) {
    (byAssignment[s.subjectName] ??= []).add(
      SubjectExamMark(examName: 'Assignment/Quiz — ${s.fileName}', termName: '', obtained: s.marksObtained, maxMarks: s.maxMarks),
    );
  }

  final subjects = {...bySubject.keys, ...byAssignment.keys}.toList()..sort();
  return [
    for (final subject in subjects)
      SubjectMarksBundle(subjectName: subject, examMarks: bySubject[subject] ?? const [], assignmentMarks: byAssignment[subject] ?? const []),
  ];
});