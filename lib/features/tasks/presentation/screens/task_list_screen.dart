import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/theme_cubit.dart';
import '../../../../core/widgets/empty_state.dart';
import '../cubit/task_cubit.dart';
import '../cubit/task_state.dart';
import '../utils/task_actions.dart';
import '../widgets/task_action_error_listener.dart';
import '../widgets/task_card.dart';
import '../widgets/task_filter_bar.dart';
import '../widgets/task_search_bar.dart';
import '../widgets/task_stats_bar.dart';

/// Main screen showing every task with search, filters and statistics.
class TaskListScreen extends StatefulWidget {
  const TaskListScreen({super.key});

  @override
  State<TaskListScreen> createState() => _TaskListScreenState();
}

class _TaskListScreenState extends State<TaskListScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TaskActionErrorListener(
      child: BlocListener<TaskCubit, TaskState>(
        listenWhen: (previous, current) =>
            previous.searchQuery != current.searchQuery &&
            current.searchQuery.isEmpty,
        listener: (context, state) {
          if (_searchController.text.isNotEmpty) {
            _searchController.clear();
          }
        },
        child: Scaffold(
          appBar: AppBar(
            title: const Text('My Tasks'),
            actions: [
              BlocBuilder<ThemeCubit, ThemeMode>(
                builder: (context, themeMode) {
                  final isDark = themeMode == ThemeMode.dark;
                  return IconButton(
                    key: const Key('theme_toggle_button'),
                    tooltip: isDark
                        ? 'Switch to light mode'
                        : 'Switch to dark mode',
                    onPressed: () => context.read<ThemeCubit>().toggleTheme(),
                    icon: Icon(
                      isDark
                          ? Icons.light_mode_rounded
                          : Icons.dark_mode_rounded,
                    ),
                  );
                },
              ),
              const SizedBox(width: 4),
            ],
          ),
          floatingActionButton: FloatingActionButton(
            key: const Key('add_task_fab'),
            tooltip: 'New task',
            onPressed: () => openTaskForm(context),
            child: const Icon(Icons.add_rounded),
          ),
          body: BlocBuilder<TaskCubit, TaskState>(
            builder: (context, state) {
              if (state.isLoading && state.tasks.isEmpty) {
                return const Center(child: CircularProgressIndicator());
              }

              if (state.hasError && state.tasks.isEmpty) {
                return AppErrorView(
                  message: state.errorMessage ?? 'Please try again.',
                  onRetry: context.read<TaskCubit>().loadTasks,
                );
              }

              return Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 760),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                    child: Column(
                      children: [
                        if (state.tasks.isNotEmpty) ...[
                          TaskStatsBar(
                            total: state.totalCount,
                            pending: state.pendingCount,
                            completed: state.completedCount,
                          ),
                          const SizedBox(height: 14),
                          TaskSearchBar(
                            controller: _searchController,
                            onChanged: context.read<TaskCubit>().searchChanged,
                          ),
                          const SizedBox(height: 10),
                          TaskFilterBar(
                            statusFilter: state.statusFilter,
                            priorityFilter: state.priorityFilter,
                            sortOption: state.sortOption,
                            onStatusChanged: context
                                .read<TaskCubit>()
                                .statusFilterChanged,
                            onPriorityChanged: context
                                .read<TaskCubit>()
                                .priorityFilterChanged,
                            onSortChanged: context
                                .read<TaskCubit>()
                                .sortChanged,
                            hasActiveFilters: state.hasActiveFilters,
                            onClearFilters: () => _clearFilters(context),
                          ),
                          const SizedBox(height: 12),
                        ],
                        Expanded(
                          child: _TaskList(
                            state: state,
                            onRefresh: context.read<TaskCubit>().refresh,
                            onCreateTask: () => openTaskForm(context),
                            onClearFilters: () => _clearFilters(context),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  void _clearFilters(BuildContext context) {
    _searchController.clear();
    context.read<TaskCubit>().clearFilters();
  }
}

class _TaskList extends StatelessWidget {
  const _TaskList({
    required this.state,
    required this.onRefresh,
    required this.onCreateTask,
    required this.onClearFilters,
  });

  final TaskState state;
  final Future<void> Function() onRefresh;
  final VoidCallback onCreateTask;
  final VoidCallback onClearFilters;

  @override
  Widget build(BuildContext context) {
    final visibleTasks = state.visibleTasks;

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: visibleTasks.isEmpty
          ? ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.only(bottom: 100),
              children: [
                const SizedBox(height: 32),
                if (state.tasks.isEmpty)
                  EmptyState(
                    key: const Key('empty_tasks_state'),
                    icon: Icons.task_alt_rounded,
                    title: 'No tasks yet',
                    message:
                        'Create your first task and start organising your day.',
                    actionLabel: 'Create task',
                    onAction: onCreateTask,
                  )
                else
                  EmptyState(
                    key: const Key('empty_filtered_state'),
                    icon: Icons.search_off_rounded,
                    title: 'No matching tasks',
                    message:
                        'Try a different search or clear the active filters.',
                    actionLabel: 'Clear filters',
                    onAction: onClearFilters,
                  ),
              ],
            )
          : ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.only(top: 4, bottom: 96),
              itemCount: visibleTasks.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final task = visibleTasks[index];
                final cubit = context.read<TaskCubit>();

                return TaskCard(
                  key: ValueKey('task_card_${task.id}'),
                  task: task,
                  onToggle: () => cubit.toggleCompletion(task.id),
                  onTap: () => openTaskDetail(context, task),
                  onEdit: () => openTaskForm(context, task: task),
                  onDelete: () => confirmAndDeleteTask(context, task),
                );
              },
            ),
    );
  }
}
