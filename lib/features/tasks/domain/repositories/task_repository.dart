import '../entities/task.dart';

/// Contract for task persistence.
///
/// The presentation layer only depends on this interface, which keeps the
/// Cubit testable and allows the storage implementation to be replaced.
abstract interface class TaskRepository {
  /// Returns every stored task.
  ///
  /// An empty storage is a valid scenario and must return an empty list.
  Future<List<Task>> getTasks();

  /// Stores a new task.
  Future<void> addTask(Task task);

  /// Replaces an existing task.
  Future<void> updateTask(Task task);

  /// Removes the task with [id].
  Future<void> deleteTask(String id);
}
