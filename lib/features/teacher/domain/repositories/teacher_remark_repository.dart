import '../entities/teacher_remark.dart';

abstract class TeacherRemarkRepository {
  Future<List<TeacherRemark>> getRemarksForClass({
    required String classId,
    required String periodName,
  });

  Future<TeacherRemark?> getRemarkForStudent({
    required String studentId,
    required String periodName,
  });

  Future<void> saveRemarks(List<TeacherRemark> remarks);
}
