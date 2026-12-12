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
  });

  final TaskListStatus status;
  final List<Task> tasks;
  final String searchQuery;
  final StatusFilter statusFilter;
  final PriorityFilter priorityFilter;
  final SortOption sortOption;
  final String? errorMessage;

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
        SortOption.dueDate => a.dueDate.compareTo(b.dueDate),
        SortOption.priority => b.priority.weight.compareTo(a.priority.weight),
        SortOption.recent => b.createdAt.compareTo(a.createdAt),
      };
    });

    return filtered;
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
  }) {
    return TaskState(
      status: status ?? this.status,
      tasks: tasks ?? this.tasks,
      searchQuery: searchQuery ?? this.searchQuery,
      statusFilter: statusFilter ?? this.statusFilter,
      priorityFilter: priorityFilter ?? this.priorityFilter,
      sortOption: sortOption ?? this.sortOption,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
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
      ];
}
