import 'package:hive_ce/hive.dart';

import '../../../../core/errors/app_exception.dart';
import '../models/task_model.dart';
import 'task_local_data_source.dart';

/// Hive-backed implementation of [TaskLocalDataSource].
///
/// Tasks are stored as plain maps so no generated adapters are required.
class HiveTaskLocalDataSource implements TaskLocalDataSource {
  HiveTaskLocalDataSource(
    this._box, {
    void Function(Object error)? onCorruptRecord,
  }) : _onCorruptRecord = onCorruptRecord;

  static const String boxName = 'tasks_box_v2';
  static const String legacyBoxName = 'tasks_box';

  final Box<dynamic> _box;
  final void Function(Object error)? _onCorruptRecord;

  @override
  Future<List<TaskModel>> getTasks() async {
    try {
      final tasks = <TaskModel>[];
      for (final value in _box.values) {
        if (value is! Map<dynamic, dynamic>) continue;
        try {
          tasks.add(TaskModel.fromMap(value));
        } on FormatException catch (error) {
          // Isolate corrupt entries so one bad record never blocks valid tasks.
          _onCorruptRecord?.call(error);
        }
      }
      return List<TaskModel>.unmodifiable(tasks);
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
