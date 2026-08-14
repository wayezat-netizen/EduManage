library;

import 'package:fpdart/fpdart.dart';

import '../../../../../core/error/failure.dart';
import '../../../../../core/persistence/hive_boxes.dart';
import '../../../../../core/persistence/id_sequence.dart';
import '../../../../../core/persistence/json_box_store.dart';
import '../../../domain/entities/assessment_item.dart';
import '../../../domain/repositories/assessment_repository.dart';
import '../../persistence/assessment_json.dart';

class InMemoryAssessmentRepository implements AssessmentRepository {
  InMemoryAssessmentRepository()
    : _store = JsonBoxStore<AssessmentItem>(
        HiveBoxes.assessments,
        encode: assessmentItemToJson,
        decode: assessmentItemFromJson,
        idOf: (item) => item.id,
      ) {
    _items.addAll(_store.readAll());
    _sequence = highestSequence(_items.map((item) => item.id), 'assessment-');
  }

  final JsonBoxStore<AssessmentItem> _store;
  final List<AssessmentItem> _items = [];
  late int _sequence;

  @override
  Future<Either<Failure, List<AssessmentItem>>> fetchForTeacher(
    String teacherId,
  ) async {
    final items = _items.where((item) => item.teacherId == teacherId).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return Right(items);
  }

  @override
  Future<Either<Failure, AssessmentItem>> create({
    required String teacherId,
    required String classId,
    required String className,
    required String subjectName,
    required String termId,
    required String termName,
    required AssessmentKind kind,
    required String title,
    String? description,
    required double maxMarks,
    DateTime? dueDate,
  }) async {
    if (title.trim().isEmpty) {
      return const Left(ValidationFailure('Title is required.'));
    }
    if (maxMarks <= 0) {
      return const Left(
        ValidationFailure('Maximum marks must be greater than zero.'),
      );
    }
    final item = AssessmentItem(
      id: 'assessment-${++_sequence}',
      teacherId: teacherId,
      classId: classId,
      className: className,
      subjectName: subjectName,
      termId: termId,
      termName: termName,
      kind: kind,
      title: title.trim(),
      description: description?.trim().isEmpty ?? true
          ? null
          : description!.trim(),
      maxMarks: maxMarks,
      dueDate: dueDate,
      createdAt: DateTime.now(),
    );
    _items.add(item);
    await _store.put(item);
    return Right(item);
  }

  @override
  Future<Either<Failure, Unit>> delete(String id) async {
    _items.removeWhere((item) => item.id == id);
    await _store.delete(id);
    return const Right(unit);
  }
}
