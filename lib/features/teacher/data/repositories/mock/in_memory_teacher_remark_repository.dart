import '../../../domain/entities/teacher_remark.dart';
import '../../../domain/repositories/teacher_remark_repository.dart';

class InMemoryTeacherRemarkRepository implements TeacherRemarkRepository {
  InMemoryTeacherRemarkRepository() {
    _seedData();
  }

  final List<TeacherRemark> _storage = [];

  void _seedData() {
    _storage.addAll([
      TeacherRemark(
        id: 'rem-01',
        studentId: 'std-01',
        studentName: 'Aamir Khan',
        classId: 'cls-6a',
        className: 'Middle 6 - A',
        periodName: 'Term 1',
        remarks: 'Exemplary performance in mathematics and sciences. Demonstrates strong leadership in group activities.',
        academicProgress: 'Excellent',
        conduct: 'Very Good',
        teacherName: 'Sir Ahmed',
        updatedAt: DateTime.now().subtract(const Duration(days: 5)),
      ),
      TeacherRemark(
        id: 'rem-02',
        studentId: 'std-02',
        studentName: 'Bisma Malik',
        classId: 'cls-6a',
        className: 'Middle 6 - A',
        periodName: 'Term 1',
        remarks: 'Good progress overall. Needs a bit more focus on homework submission punctuality.',
        academicProgress: 'Good',
        conduct: 'Good',
        teacherName: 'Sir Ahmed',
        updatedAt: DateTime.now().subtract(const Duration(days: 3)),
      ),
      TeacherRemark(
        id: 'rem-03',
        studentId: 'std-03',
        studentName: 'Chaudhry Bilal',
        classId: 'cls-6a',
        className: 'Middle 6 - A',
        periodName: 'Term 1',
        remarks: 'Consistent effort in class participation. Encouraged to participate more in sports.',
        academicProgress: 'Average',
        conduct: 'Satisfactory',
        teacherName: 'Sir Ahmed',
        updatedAt: DateTime.now().subtract(const Duration(days: 2)),
      ),
    ]);
  }

  @override
  Future<List<TeacherRemark>> getRemarksForClass({
    required String classId,
    required String periodName,
  }) async {
    return _storage
        .where((r) => r.classId == classId && r.periodName == periodName)
        .toList();
  }

  @override
  Future<TeacherRemark?> getRemarkForStudent({
    required String studentId,
    required String periodName,
  }) async {
    try {
      return _storage.firstWhere(
        (r) => r.studentId == studentId && r.periodName == periodName,
      );
    } catch (_) {
      // Return default seed remark if none saved yet
      final matchAny = _storage.where((r) => r.studentId == studentId);
      if (matchAny.isNotEmpty) {
        return matchAny.first.copyWith(periodName: periodName);
      }
      return null;
    }
  }

  @override
  Future<void> saveRemarks(List<TeacherRemark> remarks) async {
    for (final newRemark in remarks) {
      _storage.removeWhere(
        (r) =>
            r.studentId == newRemark.studentId &&
            r.periodName == newRemark.periodName,
      );
      _storage.add(newRemark);
    }
  }
}
