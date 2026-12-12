import '../../../../core/errors/app_exception.dart';
import '../../domain/entities/task.dart';
import '../../domain/repositories/task_repository.dart';
import '../datasources/task_local_data_source.dart';
import '../models/task_model.dart';

class TaskRepositoryImpl implements TaskRepository {
  TaskRepositoryImpl(this._localDataSource);

  final TaskLocalDataSource _localDataSource;

  @override
  Future<List<Task>> getTasks() async {
    try {
      final models = await _localDataSource.getTasks();
      return models.map((model) => model.toEntity()).toList(growable: false);
    } on TaskStorageException {
      rethrow;
    } catch (error) {
      throw TaskStorageException(
        'Could not load your tasks.',
        cause: error,
      );
    }
  }

  @override
  Future<void> addTask(Task task) {
    return _saveTask(task, 'Could not create the task.');
  }

  @override
  Future<void> updateTask(Task task) {
    return _saveTask(task, 'Could not update the task.');
  }

  @override
  Future<void> deleteTask(String id) async {
    try {
      await _localDataSource.deleteTask(id);
    } on TaskStorageException {
      rethrow;
    } catch (error) {
      throw TaskStorageException(
        'Could not delete the task.',
        cause: error,
      );
    }
  }

  Future<void> _saveTask(Task task, String errorMessage) async {
    try {
      await _localDataSource.saveTask(TaskModel.fromEntity(task));
    } on TaskStorageException {
      rethrow;
    } catch (error) {
      throw TaskStorageException(errorMessage, cause: error);
    }
  }
}
