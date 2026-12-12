import 'package:equatable/equatable.dart';

import '../../domain/entities/task.dart';
import '../../domain/entities/task_filters.dart';

enum TaskListStatus { initial, loading, success, failure }

class TaskState extends Equatable {
  const TaskState({
    this.status = TaskListStatus.initial,
    this.tasks = const <Task>[],
    this.searchQuery = '',
    this.statusFilter = StatusFilter.all,
    this.priorityFilter = PriorityFilter.all,
    this.sortOption = SortOption.dueDate,
    this.errorMessage,
    this.actionErrorMessage,
    this.isRefreshing = false,
    this.busyTaskIds = const <String>{},
  });

  final TaskListStatus status;
  final List<Task> tasks;
  final String searchQuery;
  final StatusFilter statusFilter;
  final PriorityFilter priorityFilter;
  final SortOption sortOption;
  final String? errorMessage;
  final String? actionErrorMessage;
  final bool isRefreshing;
  final Set<String> busyTaskIds;

  bool get isLoading =>
      status == TaskListStatus.loading || status == TaskListStatus.initial;

  bool get hasError => status == TaskListStatus.failure;

  bool get isEmpty => tasks.isEmpty;

  bool get hasActiveFilters =>
      searchQuery.trim().isNotEmpty ||
      statusFilter != StatusFilter.all ||
      priorityFilter != PriorityFilter.all;

  int get totalCount => tasks.length;

  int get pendingCount => tasks.where((task) => task.isPending).length;

  int get completedCount => tasks.where((task) => task.isCompleted).length;

  /// Tasks after applying search, status/priority filters and sorting.
  ///
  /// This is a pure derivation of the state, so the UI never contains
  /// filtering or sorting business logic.
  List<Task> get visibleTasks {
    final query = searchQuery.trim().toLowerCase();

    final filtered = tasks.where((task) {
      final matchesSearch =
          query.isEmpty || task.title.toLowerCase().contains(query);

      final matchesStatus = switch (statusFilter) {
        StatusFilter.all => true,
        StatusFilter.pending => task.isPending,
        StatusFilter.completed => task.isCompleted,
      };

      final matchesPriority = switch (priorityFilter) {
        PriorityFilter.all => true,
        PriorityFilter.low => task.priority == Priority.low,
        PriorityFilter.medium => task.priority == Priority.medium,
        PriorityFilter.high => task.priority == Priority.high,
      };

      return matchesSearch && matchesStatus && matchesPriority;
    }).toList();

    filtered.sort((a, b) {
      if (a.isCompleted != b.isCompleted) {
        return a.isCompleted ? 1 : -1;
      }

      return switch (sortOption) {
        SortOption.dueDate => _compareByDueDate(a, b),
        SortOption.priority => _compareByPriority(a, b),
        SortOption.recent => _compareByRecent(a, b),
      };
    });

    return filtered;
  }

  static int _compareByDueDate(Task a, Task b) {
    final byDate = a.dueDate.compareTo(b.dueDate);
    if (byDate != 0) return byDate;
    final byPriority = b.priority.weight.compareTo(a.priority.weight);
    if (byPriority != 0) return byPriority;
    return b.createdAt.compareTo(a.createdAt);
  }

  static int _compareByPriority(Task a, Task b) {
    final byPriority = b.priority.weight.compareTo(a.priority.weight);
    if (byPriority != 0) return byPriority;
    final byDate = a.dueDate.compareTo(b.dueDate);
    if (byDate != 0) return byDate;
    return b.createdAt.compareTo(a.createdAt);
  }

  static int _compareByRecent(Task a, Task b) {
    final byCreated = b.createdAt.compareTo(a.createdAt);
    if (byCreated != 0) return byCreated;
    return a.dueDate.compareTo(b.dueDate);
  }

  TaskState copyWith({
    TaskListStatus? status,
    List<Task>? tasks,
    String? searchQuery,
    StatusFilter? statusFilter,
    PriorityFilter? priorityFilter,
    SortOption? sortOption,
    String? errorMessage,
    bool clearError = false,
    String? actionErrorMessage,
    bool clearActionError = false,
    bool? isRefreshing,
    Set<String>? busyTaskIds,
  }) {
    return TaskState(
      status: status ?? this.status,
      tasks: tasks ?? this.tasks,
      searchQuery: searchQuery ?? this.searchQuery,
      statusFilter: statusFilter ?? this.statusFilter,
      priorityFilter: priorityFilter ?? this.priorityFilter,
      sortOption: sortOption ?? this.sortOption,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      actionErrorMessage: clearActionError
          ? null
          : (actionErrorMessage ?? this.actionErrorMessage),
      isRefreshing: isRefreshing ?? this.isRefreshing,
      busyTaskIds: busyTaskIds ?? this.busyTaskIds,
    );
  }

  @override
  List<Object?> get props => [
    status,
    tasks,
    searchQuery,
    statusFilter,
    priorityFilter,
    sortOption,
    errorMessage,
    actionErrorMessage,
    isRefreshing,
    busyTaskIds,
  ];
}
