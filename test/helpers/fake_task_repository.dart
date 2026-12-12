import 'package:taskmanagement/features/tasks/domain/entities/task.dart';
import 'package:taskmanagement/features/tasks/domain/repositories/task_repository.dart';

/// In-memory repository used by widget tests.
class FakeTaskRepository implements TaskRepository {
  FakeTaskRepository([List<Task>? initialTasks])
      : _tasks = List<Task>.of(initialTasks ?? const <Task>[]);

  final List<Task> _tasks;

  /// When set, every operation throws this error.
  Object? failure;

  int getTasksCallCount = 0;

  List<Task> get tasks => List<Task>.unmodifiable(_tasks);

  void _throwIfNeeded() {
    final error = failure;
    if (error != null) throw error;
  }

  @override
  Future<List<Task>> getTasks() async {
    getTasksCallCount++;
    _throwIfNeeded();
    return List<Task>.of(_tasks);
  }

  @override
  Future<void> addTask(Task task) async {
    _throwIfNeeded();
    _tasks.add(task);
  }

  @override
  Future<void> updateTask(Task task) async {
    _throwIfNeeded();
    final index = _tasks.indexWhere((item) => item.id == task.id);
    if (index == -1) {
      throw StateError('Task not found: ${task.id}');
    }
    _tasks[index] = task;
  }

  @override
  Future<void> deleteTask(String id) async {
    _throwIfNeeded();
    _tasks.removeWhere((task) => task.id == id);
  }
}
