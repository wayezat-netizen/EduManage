/// Offline [TeacherRemarkRepository] — monthly remarks are persisted in a Hive
/// box, so what a teacher wrote is still there after a hard refresh or a
/// restart. It used to be a plain in-memory list seeded with invented students
/// and remarks, which meant real entries vanished with the tab and the screen
/// opened showing fictional pupils.
///
/// One box entry per class + report period, which makes "load this term's
/// remarks for this class" a single keyed read.
library;

import '../../../../../core/persistence/hive_boxes.dart';
import '../../../../../core/persistence/json_box_store.dart';
import '../../../domain/entities/teacher_remark.dart';
import '../../../domain/repositories/teacher_remark_repository.dart';

/// The box key for one class's remarks in one period. Sanitised so a period
/// name containing the separator cannot collide with a different sheet.
String teacherRemarkStorageKey({
  required String classId,
  required String periodName,
}) {
  String clean(String s) => s.replaceAll('|', '/').trim().toLowerCase();
  return '${clean(classId)}|${clean(periodName)}';
}

class InMemoryTeacherRemarkRepository implements TeacherRemarkRepository {
  final _store = JsonListStore<TeacherRemark>(
    HiveBoxes.teacherRemarks,
    encode: (r) => r.toJson(),
    decode: TeacherRemark.fromJson,
  );

  @override
  Future<List<TeacherRemark>> getRemarksForClass({
    required String classId,
    required String periodName,
  }) async => _store.read(
    teacherRemarkStorageKey(classId: classId, periodName: periodName),
  );

  @override
  Future<TeacherRemark?> getRemarkForStudent({
    required String studentId,
    required String periodName,
  }) async {
    // The student's class is not known here, so scan every sheet. Reading the
    // whole box is cheap — it holds one small list per class/period, not one
    // entry per student.
    for (final sheet in _store.readAll().values) {
      for (final remark in sheet) {
        if (remark.studentId == studentId && remark.periodName == periodName) {
          return remark;
        }
      }
    }
    return null;
  }

  @override
  Future<void> saveRemarks(List<TeacherRemark> remarks) async {
    // Group by the sheet each remark belongs to, so one save call can span
    // more than one class/period without clobbering the others.
    final byKey = <String, List<TeacherRemark>>{};
    for (final remark in remarks) {
      final key = teacherRemarkStorageKey(
        classId: remark.classId,
        periodName: remark.periodName,
      );
      byKey.putIfAbsent(key, () => []).add(remark);
    }

    for (final entry in byKey.entries) {
      final incoming = {for (final r in entry.value) r.studentId: r};
      // Keep everyone the caller did not mention — saving one student's remark
      // must not wipe the rest of the class.
      final merged = <TeacherRemark>[
        for (final existing in _store.read(entry.key))
          if (!incoming.containsKey(existing.studentId)) existing,
        ...incoming.values,
      ];
      if (merged.isEmpty) {
        await _store.delete(entry.key);
      } else {
        await _store.put(entry.key, merged);
      }
    }
  }
}
