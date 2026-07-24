/// Plain Dart model (no Freezed → no codegen needed) for one homework item a
/// teacher has assigned to one class. Backs the Teacher Dashboard timeline's
/// edit + done/not-done controls.
library;

class TeacherHomeworkItem {
  final String id;
  final String classId;
  final String className;
  final String subjectName;
  final String title;
  final DateTime dueDate;
  final String dueTime;
  final bool done;

  const TeacherHomeworkItem({
    required this.id,
    required this.classId,
    required this.className,
    required this.subjectName,
    required this.title,
    required this.dueDate,
    required this.dueTime,
    this.done = false,
  });

  TeacherHomeworkItem copyWith({
    String? title,
    DateTime? dueDate,
    String? dueTime,
    bool? done,
  }) {
    return TeacherHomeworkItem(
      id: id,
      classId: classId,
      className: className,
      subjectName: subjectName,
      title: title ?? this.title,
      dueDate: dueDate ?? this.dueDate,
      dueTime: dueTime ?? this.dueTime,
      done: done ?? this.done,
    );
  }
}