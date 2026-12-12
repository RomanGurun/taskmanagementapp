import 'package:taskmanagement/features/tasks/domain/entities/task.dart';

/// Creates a predictable task for tests.
Task buildTask({
  String id = 'task-1',
  String title = 'Prepare project proposal',
  String description = 'Outline the goals and timeline.',
  Priority priority = Priority.medium,
  DateTime? dueDate,
  bool isCompleted = false,
  DateTime? createdAt,
}) {
  return Task(
    id: id,
    title: title,
    description: description,
    priority: priority,
    dueDate: dueDate ?? DateTime(2030, 1, 1),
    isCompleted: isCompleted,
    createdAt: createdAt ?? DateTime(2026, 1, 1),
  );
}
