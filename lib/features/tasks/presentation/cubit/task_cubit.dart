import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';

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
  TaskCubit(
    this._repository, {
    String Function()? idGenerator,
    DateTime Function()? clock,
  }) : _idGenerator = idGenerator ?? _defaultIdGenerator,
       _clock = clock ?? DateTime.now,
       super(const TaskState());

  static const Uuid _uuid = Uuid();

  static String _defaultIdGenerator() => _uuid.v4();

  final TaskRepository _repository;
  final String Function() _idGenerator;
  final DateTime Function() _clock;

  Future<bool> saveTask({
    Task? existingTask,
    required String title,
    String description = '',
    required Priority priority,
    required DateTime dueDate,
  }) {
    final normalizedDueDate = Task.normalizeDate(dueDate);
    if (existingTask != null) {
      return updateTask(
        existingTask.copyWith(
          title: title,
          description: description,
          priority: priority,
          dueDate: normalizedDueDate,
        ),
      );
    }

    return addTask(
      Task(
        id: _idGenerator(),
        title: title,
        description: description,
        priority: priority,
        dueDate: normalizedDueDate,
        createdAt: _clock(),
      ),
    );
  }

  Future<void> loadTasks({bool isRefresh = false}) async {
    if (isRefresh) {
      emit(state.copyWith(isRefreshing: true, clearActionError: true));
    } else {
      emit(
        state.copyWith(
          status: TaskListStatus.loading,
          clearError: true,
          clearActionError: true,
        ),
      );
    }

    try {
      final tasks = await _repository.getTasks();
      emit(
        state.copyWith(
          status: TaskListStatus.success,
          tasks: tasks,
          isRefreshing: false,
          clearError: true,
          clearActionError: true,
        ),
      );
    } on Object catch (error) {
      final message = _messageFor(error);
      if (isRefresh && state.tasks.isNotEmpty) {
        emit(state.copyWith(isRefreshing: false, actionErrorMessage: message));
      } else {
        emit(
          state.copyWith(
            status: TaskListStatus.failure,
            isRefreshing: false,
            errorMessage: message,
          ),
        );
      }
    }
  }

  Future<void> refresh() => loadTasks(isRefresh: true);

  Future<bool> addTask(Task task) async {
    try {
      final normalized = _normalizeAndValidate(task);
      if (state.tasks.any((item) => item.id == normalized.id)) {
        emit(
          state.copyWith(
            actionErrorMessage: 'A task with this ID already exists.',
          ),
        );
        return false;
      }

      await _repository.addTask(normalized);
      emit(
        state.copyWith(
          status: TaskListStatus.success,
          tasks: [...state.tasks, normalized],
          clearError: true,
          clearActionError: true,
        ),
      );
      return true;
    } on Object catch (error) {
      emit(state.copyWith(actionErrorMessage: _messageFor(error)));
      return false;
    }
  }

  Future<bool> updateTask(Task task) async {
    if (state.busyTaskIds.contains(task.id)) return false;

    if (!state.tasks.any((item) => item.id == task.id)) {
      emit(state.copyWith(actionErrorMessage: 'This task no longer exists.'));
      return false;
    }

    final Task normalized;
    try {
      normalized = _normalizeAndValidate(task);
    } on Object catch (error) {
      emit(state.copyWith(actionErrorMessage: _messageFor(error)));
      return false;
    }

    emit(state.copyWith(busyTaskIds: {...state.busyTaskIds, normalized.id}));

    try {
      await _repository.updateTask(normalized);
      final updatedTasks = state.tasks
          .map((item) => item.id == normalized.id ? normalized : item)
          .toList();
      emit(
        state.copyWith(
          status: TaskListStatus.success,
          tasks: updatedTasks,
          clearError: true,
          clearActionError: true,
          busyTaskIds: _withoutBusyId(normalized.id),
        ),
      );
      return true;
    } on Object catch (error) {
      emit(
        state.copyWith(
          actionErrorMessage: _messageFor(error),
          busyTaskIds: _withoutBusyId(normalized.id),
        ),
      );
      return false;
    }
  }

  Future<bool> deleteTask(String id) async {
    if (state.busyTaskIds.contains(id)) return false;

    if (!state.tasks.any((task) => task.id == id)) {
      emit(state.copyWith(actionErrorMessage: 'This task no longer exists.'));
      return false;
    }

    emit(state.copyWith(busyTaskIds: {...state.busyTaskIds, id}));

    try {
      await _repository.deleteTask(id);
      final remainingTasks = state.tasks
          .where((task) => task.id != id)
          .toList();
      emit(
        state.copyWith(
          status: TaskListStatus.success,
          tasks: remainingTasks,
          searchQuery: remainingTasks.isEmpty ? '' : state.searchQuery,
          statusFilter: remainingTasks.isEmpty
              ? StatusFilter.all
              : state.statusFilter,
          priorityFilter: remainingTasks.isEmpty
              ? PriorityFilter.all
              : state.priorityFilter,
          clearError: true,
          clearActionError: true,
          busyTaskIds: _withoutBusyId(id),
        ),
      );
      return true;
    } on Object catch (error) {
      emit(
        state.copyWith(
          actionErrorMessage: _messageFor(error),
          busyTaskIds: _withoutBusyId(id),
        ),
      );
      return false;
    }
  }

  Future<bool> toggleCompletion(String id) async {
    final task = state.tasks.where((item) => item.id == id).firstOrNull;

    if (task == null) {
      emit(state.copyWith(actionErrorMessage: 'This task no longer exists.'));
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

  void clearActionError() {
    if (state.actionErrorMessage == null) return;
    emit(state.copyWith(clearActionError: true));
  }

  Set<String> _withoutBusyId(String id) {
    return state.busyTaskIds.where((item) => item != id).toSet();
  }

  Task _normalizeAndValidate(Task task) {
    final trimmedId = task.id.trim();
    if (trimmedId.isEmpty) {
      throw const TaskValidationException('Task ID is required.');
    }

    final trimmedTitle = task.title.trim();
    if (trimmedTitle.isEmpty) {
      throw const TaskValidationException('Title is required.');
    }
    if (trimmedTitle.length > Task.maxTitleLength) {
      throw const TaskValidationException(
        'Title must be ${Task.maxTitleLength} characters or fewer.',
      );
    }

    final trimmedDescription = task.description.trim();
    if (trimmedDescription.length > Task.maxDescriptionLength) {
      throw const TaskValidationException(
        'Description must be ${Task.maxDescriptionLength} characters or fewer.',
      );
    }

    return task.copyWith(
      id: trimmedId,
      title: trimmedTitle,
      description: trimmedDescription,
    );
  }

  String _messageFor(Object error) {
    if (error is AppException) return error.message;
    return 'Something went wrong. Please try again.';
  }
}
