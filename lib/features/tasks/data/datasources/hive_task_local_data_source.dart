import 'package:hive_ce/hive.dart';

import '../../../../core/errors/app_exception.dart';
import '../models/task_model.dart';
import 'task_local_data_source.dart';

/// Hive-backed implementation of [TaskLocalDataSource].
///
/// Tasks are stored as plain maps so no generated adapters are required.
class HiveTaskLocalDataSource implements TaskLocalDataSource {
  HiveTaskLocalDataSource(this._box);

  static const String boxName = 'tasks_box';

  final Box<dynamic> _box;

  @override
  Future<List<TaskModel>> getTasks() async {
    try {
      return _box.values
          .whereType<Map<dynamic, dynamic>>()
          .map(TaskModel.fromMap)
          .toList(growable: false);
    } on TaskStorageException {
      rethrow;
    } catch (error) {
      throw TaskStorageException(
        'Could not load your tasks from local storage.',
        cause: error,
      );
    }
  }

  @override
  Future<void> saveTask(TaskModel task) async {
    try {
      await _box.put(task.id, task.toMap());
    } catch (error) {
      throw TaskStorageException(
        'Could not save the task to local storage.',
        cause: error,
      );
    }
  }

  @override
  Future<void> deleteTask(String id) async {
    try {
      await _box.delete(id);
    } catch (error) {
      throw TaskStorageException(
        'Could not delete the task from local storage.',
        cause: error,
      );
    }
  }
}
