import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/utils/date_formatter.dart';
import '../../domain/entities/task.dart';
import '../cubit/task_cubit.dart';
import '../cubit/task_state.dart';
import '../utils/task_actions.dart';
import '../widgets/priority_badge.dart';
import '../widgets/status_badge.dart';
import '../widgets/task_action_error_listener.dart';

/// Displays complete details and quick actions for a single task.
class TaskDetailScreen extends StatelessWidget {
  const TaskDetailScreen({required this.taskId, super.key});

  final String taskId;

  @override
  Widget build(BuildContext context) {
    return TaskActionErrorListener(
      child: BlocSelector<TaskCubit, TaskState, ({Task? task, bool isBusy})>(
        selector: (state) {
          Task? task;
          for (final item in state.tasks) {
            if (item.id == taskId) {
              task = item;
              break;
            }
          }
          return (task: task, isBusy: state.busyTaskIds.contains(taskId));
        },
        builder: (context, selected) {
          final task = selected.task;
          if (task == null) {
            return Scaffold(
              appBar: AppBar(title: const Text('Task details')),
              body: const Center(
                child: Text('This task is no longer available.'),
              ),
            );
          }

          final theme = Theme.of(context);
          final colorScheme = theme.colorScheme;
          final isBusy = selected.isBusy;
          final isOverdue = task.isOverdue;

          return Scaffold(
            appBar: AppBar(
              title: const Text('Task details'),
              actions: [
                IconButton(
                  key: const Key('detail_edit_button'),
                  tooltip: 'Edit task',
                  onPressed: isBusy
                      ? null
                      : () => openTaskForm(context, task: task),
                  icon: const Icon(Icons.edit_outlined),
                ),
                IconButton(
                  key: const Key('detail_delete_button'),
                  tooltip: 'Delete task',
                  onPressed: isBusy ? null : () => _handleDelete(context, task),
                  icon: Icon(
                    Icons.delete_outline_rounded,
                    color: colorScheme.error,
                  ),
                ),
                const SizedBox(width: 4),
              ],
            ),
            body: SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 680),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            PriorityBadge(priority: task.priority),
                            StatusBadge(isCompleted: task.isCompleted),
                            if (isOverdue)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: colorScheme.errorContainer,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  'Overdue',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: colorScheme.onErrorContainer,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Text(
                          task.title,
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            decoration: task.isCompleted
                                ? TextDecoration.lineThrough
                                : null,
                          ),
                        ),
                        const SizedBox(height: 20),
                        _DetailCard(
                          title: 'Description',
                          child: Text(
                            task.description.trim().isEmpty
                                ? 'No description provided.'
                                : task.description,
                            style: theme.textTheme.bodyLarge?.copyWith(
                              color: task.description.trim().isEmpty
                                  ? colorScheme.onSurfaceVariant
                                  : colorScheme.onSurface,
                              fontStyle: task.description.trim().isEmpty
                                  ? FontStyle.italic
                                  : FontStyle.normal,
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        _DetailCard(
                          title: 'Schedule & info',
                          child: Column(
                            children: [
                              _MetadataRow(
                                icon: Icons.event_rounded,
                                label: 'Due date',
                                value: formatDate(task.dueDate),
                                valueColor: isOverdue
                                    ? colorScheme.error
                                    : null,
                              ),
                              const Divider(height: 20),
                              _MetadataRow(
                                icon: Icons.calendar_today_rounded,
                                label: 'Created',
                                value: formatDate(task.createdAt),
                              ),
                              const Divider(height: 20),
                              _MetadataRow(
                                icon: Icons.flag_outlined,
                                label: 'Priority',
                                value: task.priority.label,
                              ),
                              const Divider(height: 20),
                              _MetadataRow(
                                icon: Icons.task_alt_rounded,
                                label: 'Status',
                                value: task.statusLabel,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),
                        FilledButton.icon(
                          key: const Key('detail_toggle_status_button'),
                          onPressed: isBusy
                              ? null
                              : () => context
                                    .read<TaskCubit>()
                                    .toggleCompletion(task.id),
                          icon: Icon(
                            task.isCompleted
                                ? Icons.replay_rounded
                                : Icons.check_rounded,
                          ),
                          label: Text(
                            task.isCompleted
                                ? 'Mark as pending'
                                : 'Mark as completed',
                          ),
                          style: FilledButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _handleDelete(BuildContext context, Task task) async {
    final deleted = await confirmAndDeleteTask(context, task);
    if (deleted && context.mounted) {
      Navigator.of(context).pop();
    }
  }
}

class _DetailCard extends StatelessWidget {
  const _DetailCard({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: colorScheme.outlineVariant.withValues(alpha: 0.55),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: theme.textTheme.labelLarge?.copyWith(
              color: colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }
}

class _MetadataRow extends StatelessWidget {
  const _MetadataRow({
    required this.icon,
    required this.label,
    required this.value,
    this.valueColor,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Row(
      children: [
        Icon(icon, size: 18, color: colorScheme.onSurfaceVariant),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            label,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: valueColor ?? colorScheme.onSurface,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}
