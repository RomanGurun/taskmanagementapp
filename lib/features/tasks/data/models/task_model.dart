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

  static const int currentSchemaVersion = 1;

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
    final rawDueDate = map['dueDate'];
    final rawCreatedAt = map['createdAt'];
    final rawDescription = map['description'];
    final rawCompleted = map['isCompleted'];

    if (id is! String ||
        id.trim().isEmpty ||
        title is! String ||
        title.trim().isEmpty ||
        rawDueDate is! String) {
      throw const FormatException('Stored task is missing required fields.');
    }

    final parsedDueDate = DateTime.tryParse(rawDueDate);
    if (parsedDueDate == null) {
      throw const FormatException('Stored task has an invalid dueDate.');
    }

    final DateTime parsedCreatedAt;
    if (rawCreatedAt == null) {
      parsedCreatedAt = parsedDueDate;
    } else if (rawCreatedAt is String) {
      final parsed = DateTime.tryParse(rawCreatedAt);
      if (parsed == null) {
        throw const FormatException('Stored task has an invalid createdAt.');
      }
      parsedCreatedAt = parsed;
    } else {
      throw const FormatException('Stored task has an invalid createdAt.');
    }

    if (rawDescription != null && rawDescription is! String) {
      throw const FormatException('Stored task has an invalid description.');
    }
    if (rawCompleted != null && rawCompleted is! bool) {
      throw const FormatException('Stored task has an invalid isCompleted.');
    }

    return TaskModel(
      id: id,
      title: title,
      description: rawDescription as String? ?? '',
      priority: _priorityFromName(map['priority']),
      dueDate: parsedDueDate,
      isCompleted: rawCompleted as bool? ?? false,
      createdAt: parsedCreatedAt,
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
      'schemaVersion': currentSchemaVersion,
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
