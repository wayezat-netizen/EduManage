import 'dart:typed_data';

import '../../../domain/entities/homework_item.dart';
import '../../../domain/entities/homework_submission.dart';

class InMemoryHomeworkRepository {
  final List<HomeworkItem> _items = [];
  final List<HomeworkSubmission> _submissions = [];
  var _seq = 0;

  List<HomeworkItem> fetchForClass(String classId) =>
      _items.where((h) => h.classId == classId).toList()..sort((a, b) => b.assignedAt.compareTo(a.assignedAt));

  /// Only this teacher's own assigned homework — fixes cross-teacher visibility bug.
  List<HomeworkItem> fetchAllAssignedByTeacher(String teacherId) =>
      _items.where((h) => h.teacherId == teacherId).toList()
        ..sort((a, b) => b.assignedAt.compareTo(a.assignedAt));

  HomeworkItem assign({
    required String teacherId,
    required String classId,
    required String className,
    required String subjectName,
    required String title,
    required String description,
    required DateTime dueDate,
    String? attachmentName,
    Uint8List? attachmentBytes,
  }) {
    final item = HomeworkItem(
      id: 'hw-${++_seq}',
      teacherId: teacherId,
      classId: classId,
      className: className,
      subjectName: subjectName,
      title: title,
      description: description,
      dueDate: dueDate,
      assignedAt: DateTime.now(),
      attachmentName: attachmentName,
      attachmentBytes: attachmentBytes,
    );
    _items.add(item);
    return item;
  }

  List<HomeworkSubmission> submissionsFor(String homeworkId) => _submissions.where((s) => s.homeworkId == homeworkId).toList();

  HomeworkSubmission submit({
    required String homeworkId,
    required String studentId,
    required String studentName,
    required String fileName,
    required DateTime dueDate,
  }) {
    _submissions.removeWhere((s) => s.homeworkId == homeworkId && s.studentId == studentId);
    final submission = HomeworkSubmission(
      id: 'hwsub-${++_seq}',
      homeworkId: homeworkId,
      studentId: studentId,
      studentName: studentName,
      fileName: fileName,
      submittedAt: DateTime.now(),
      dueDate: dueDate,
    );
    _submissions.add(submission);
    return submission;
  }

  bool hasSubmitted(String homeworkId, String studentId) =>
      _submissions.any((s) => s.homeworkId == homeworkId && s.studentId == studentId);
}