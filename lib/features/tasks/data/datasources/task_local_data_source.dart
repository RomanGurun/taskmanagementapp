import '../models/task_model.dart';

/// Abstraction over the local persistence mechanism.
///
/// The repository depends on this contract instead of Hive directly, making
/// storage failures easy to mock in tests.
abstract interface class TaskLocalDataSource {
  Future<List<TaskModel>> getTasks();

  /// Inserts or replaces a task by its id.
  Future<void> saveTask(TaskModel task);

  Future<void> deleteTask(String id);
}
