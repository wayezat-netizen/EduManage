class HomeworkSubmission {
  const HomeworkSubmission({
    required this.id,
    required this.homeworkId,
    required this.studentId,
    required this.studentName,
    required this.fileName,
    required this.submittedAt,
    required this.dueDate,
  });

  final String id;
  final String homeworkId;
  final String studentId;
  final String studentName;
  final String fileName;
  final DateTime submittedAt;
  final DateTime dueDate;

  bool get isLate => submittedAt.isAfter(dueDate);
}