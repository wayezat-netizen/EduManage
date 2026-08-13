import 'dart:typed_data';
import 'package:fpdart/fpdart.dart';

import '../../../../../core/error/failure.dart';
import '../../../../../core/persistence/hive_boxes.dart';
import '../../../../../core/persistence/id_sequence.dart';
import '../../../../../core/persistence/json_box_store.dart';
import '../../../domain/entities/homework_item.dart';
import '../../../domain/entities/homework_submission.dart';
import '../../../domain/repositories/homework_repository.dart';
import '../../persistence/homework_json.dart';

class InMemoryHomeworkRepository implements HomeworkRepository {
  InMemoryHomeworkRepository() {
    _items.addAll(_itemStore.read(_itemsKey));
    _submissions.addAll(_submissionStore.read(_submissionsKey));
    _seq = highestSequenceAcross(
      [..._items.map((i) => i.id), ..._submissions.map((s) => s.id)],
      const ['hw-', 'hwsub-'],
    );
  }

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

  @override
  Future<Either<Failure, List<HomeworkItem>>> fetchForClass(String classId) async {
    final list = _items.where((h) => h.classId == classId).toList()
      ..sort((a, b) => b.assignedAt.compareTo(a.assignedAt));
    return Right(list);
  }

  @override
  Future<Either<Failure, List<HomeworkItem>>> fetchAllAssignedByTeacher(String teacherId) async {
    final list = _items.where((h) => h.teacherId == teacherId).toList()
      ..sort((a, b) => b.assignedAt.compareTo(a.assignedAt));
    return Right(list);
  }

  @override
  Future<Either<Failure, HomeworkItem>> assign({
    required String teacherId,
    required String classId,
    required String className,
    required String subjectName,
    required String title,
    required String description,
    required DateTime dueDate,
    String? attachmentName,
    Uint8List? attachmentBytes,
  }) async {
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
    return Right(item);
  }

  @override
  Future<Either<Failure, List<HomeworkSubmission>>> submissionsFor(String homeworkId) async {
    final list = _submissions.where((s) => s.homeworkId == homeworkId).toList();
    return Right(list);
  }

  @override
  Future<Either<Failure, HomeworkSubmission>> submit({
    required String homeworkId,
    required String studentId,
    required String studentName,
    required String fileName,
    required DateTime dueDate,
  }) async {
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
    return Right(submission);
  }

  @override
  Future<Either<Failure, bool>> hasSubmitted(String homeworkId, String studentId) async {
    final exists = _submissions.any((s) => s.homeworkId == homeworkId && s.studentId == studentId);
    return Right(exists);
  }
}