import '../../domain/entities/task.dart';

/// Data transfer object for local storage.
///
/// Keeping a separate model means the domain entity never has to know about
/// Hive or map serialization details.
class TaskModel {
  const TaskModel({
    required this.id,
    required this.title,
    required this.description,
    required this.priority,
    required this.dueDate,
    required this.isCompleted,
    required this.createdAt,
  });

  factory TaskModel.fromEntity(Task task) {
    return TaskModel(
      id: task.id,
      title: task.title,
      description: task.description,
      priority: task.priority,
      dueDate: task.dueDate,
      isCompleted: task.isCompleted,
      createdAt: task.createdAt,
    );
  }

  factory TaskModel.fromMap(Map<dynamic, dynamic> map) {
    final id = map['id'];
    final title = map['title'];
    final dueDate = map['dueDate'];
    final createdAt = map['createdAt'];

    if (id is! String || title is! String || dueDate is! String) {
      throw const FormatException('Stored task is missing required fields.');
    }

    return TaskModel(
      id: id,
      title: title,
      description: map['description'] as String? ?? '',
      priority: _priorityFromName(map['priority']),
      dueDate: DateTime.parse(dueDate),
      isCompleted: map['isCompleted'] as bool? ?? false,
      createdAt: createdAt is String
          ? DateTime.parse(createdAt)
          : DateTime.parse(dueDate),
    );
  }

  final String id;
  final String title;
  final String description;
  final Priority priority;
  final DateTime dueDate;
  final bool isCompleted;
  final DateTime createdAt;

  Task toEntity() {
    return Task(
      id: id,
      title: title,
      description: description,
      priority: priority,
      dueDate: dueDate,
      isCompleted: isCompleted,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'priority': priority.name,
      'dueDate': dueDate.toIso8601String(),
      'isCompleted': isCompleted,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  static Priority _priorityFromName(Object? rawName) {
    return Priority.values.firstWhere(
      (priority) => priority.name == rawName,
      orElse: () => Priority.medium,
    );
  }
}
