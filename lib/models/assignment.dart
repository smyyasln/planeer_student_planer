class Assignment {
  final String id;
  final String title;
  final String courseId;
  final DateTime dueDate;
  bool isCompleted;

  Assignment({
    required this.id,
    required this.title,
    required this.courseId,
    required this.dueDate,
    this.isCompleted = false,
  });
}
