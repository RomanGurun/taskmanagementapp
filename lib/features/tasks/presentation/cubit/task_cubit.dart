import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/app_exception.dart';
import '../../domain/entities/task.dart';
import '../../domain/entities/task_filters.dart';
import '../../domain/repositories/task_repository.dart';
import 'task_state.dart';

/// Owns every task-related business operation.
///
/// The Cubit talks to the [TaskRepository] abstraction, never to Hive or any
/// widget. Actions return `true` when persistence succeeded so the UI can
/// decide whether to close a form or show feedback.
class TaskCubit extends Cubit<TaskState> {
  TaskCubit(this._repository) : super(const TaskState());

  final TaskRepository _repository;

  Future<void> loadTasks() async {
    emit(state.copyWith(status: TaskListStatus.loading, clearError: true));

    try {
      final tasks = await _repository.getTasks();
      emit(
        state.copyWith(
          status: TaskListStatus.success,
          tasks: tasks,
          clearError: true,
        ),
      );
    } on Object catch (error) {
      emit(
        state.copyWith(
          status: TaskListStatus.failure,
          errorMessage: _messageFor(error),
        ),
      );
    }
  }

  Future<void> refresh() => loadTasks();

  Future<bool> addTask(Task task) async {
    try {
      await _repository.addTask(task);
      emit(
        state.copyWith(
          status: TaskListStatus.success,
          tasks: [...state.tasks, task],
          clearError: true,
        ),
      );
      return true;
    } on Object catch (error) {
      emit(state.copyWith(errorMessage: _messageFor(error)));
      return false;
    }
  }

  Future<bool> updateTask(Task task) async {
    final index = state.tasks.indexWhere((item) => item.id == task.id);

    if (index == -1) {
      emit(state.copyWith(errorMessage: 'This task no longer exists.'));
      return false;
    }

    try {
      await _repository.updateTask(task);
      final updatedTasks = [...state.tasks]..[index] = task;
      emit(
        state.copyWith(
          status: TaskListStatus.success,
          tasks: updatedTasks,
          clearError: true,
        ),
      );
      return true;
    } on Object catch (error) {
      emit(state.copyWith(errorMessage: _messageFor(error)));
      return false;
    }
  }

  Future<bool> deleteTask(String id) async {
    if (!state.tasks.any((task) => task.id == id)) {
      emit(state.copyWith(errorMessage: 'This task no longer exists.'));
      return false;
    }

    try {
      await _repository.deleteTask(id);
      emit(
        state.copyWith(
          tasks: state.tasks.where((task) => task.id != id).toList(),
          clearError: true,
        ),
      );
      return true;
    } on Object catch (error) {
      emit(state.copyWith(errorMessage: _messageFor(error)));
      return false;
    }
  }

  Future<bool> toggleCompletion(String id) async {
    final task = state.tasks.where((item) => item.id == id).firstOrNull;

    if (task == null) {
      emit(state.copyWith(errorMessage: 'This task no longer exists.'));
      return false;
    }

    return updateTask(task.copyWith(isCompleted: !task.isCompleted));
  }

  void searchChanged(String query) {
    emit(state.copyWith(searchQuery: query));
  }

  void statusFilterChanged(StatusFilter filter) {
    emit(state.copyWith(statusFilter: filter));
  }

  void priorityFilterChanged(PriorityFilter filter) {
    emit(state.copyWith(priorityFilter: filter));
  }

  void sortChanged(SortOption option) {
    emit(state.copyWith(sortOption: option));
  }

  void clearFilters() {
    emit(
      state.copyWith(
        searchQuery: '',
        statusFilter: StatusFilter.all,
        priorityFilter: PriorityFilter.all,
      ),
    );
  }

  void clearError() {
    if (state.errorMessage == null) return;
    emit(state.copyWith(clearError: true));
  }

  String _messageFor(Object error) {
    if (error is AppException) return error.message;
    return 'Something went wrong. Please try again.';
  }
}
