import 'dart:typed_data';

import '../../../../../core/persistence/hive_boxes.dart';
import '../../../../../core/persistence/id_sequence.dart';
import '../../../../../core/persistence/json_box_store.dart';
import '../../../domain/entities/homework_item.dart';
import '../../../domain/entities/homework_submission.dart';
import '../../persistence/homework_json.dart';

class InMemoryHomeworkRepository {
  InMemoryHomeworkRepository() {
    // Assigned homework and student submissions are now durable — a teacher's
    // whole assignment list used to reset to empty on every launch.
    _items.addAll(_itemStore.read(_itemsKey));
    _submissions.addAll(_submissionStore.read(_submissionsKey));
    // One counter mints both `hw-…` and `hwsub-…`; resume past whichever is
    // higher so a restart can never re-issue a live id.
    _seq = highestSequenceAcross(
      [..._items.map((i) => i.id), ..._submissions.map((s) => s.id)],
      const ['hw-', 'hwsub-'],
    );
  }

  // Two lists, two keys, one box — the keys never collide, so this stays a
  // single Hive box while each list keeps its own decoder.
  static const _itemsKey = 'items';
  static const _submissionsKey = 'submissions';

  final _itemStore = JsonListStore<HomeworkItem>(
    HiveBoxes.homework,
    encode: homeworkItemToJson,
    decode: homeworkItemFromJson,
  );
  final _submissionStore = JsonListStore<HomeworkSubmission>(
    HiveBoxes.homework,
    encode: homeworkSubmissionToJson,
    decode: homeworkSubmissionFromJson,
  );

  final List<HomeworkItem> _items = [];
  final List<HomeworkSubmission> _submissions = [];
  late int _seq;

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
    persistInBackground(_itemStore.put(_itemsKey, _items), 'homework list');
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
    persistInBackground(
      _submissionStore.put(_submissionsKey, _submissions),
      'homework submissions',
    );
    return submission;
  }

  bool hasSubmitted(String homeworkId, String studentId) =>
      _submissions.any((s) => s.homeworkId == homeworkId && s.studentId == studentId);
}