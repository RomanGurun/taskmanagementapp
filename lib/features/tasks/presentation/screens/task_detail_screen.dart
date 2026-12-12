import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/utils/date_formatter.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../domain/entities/task.dart';
import '../cubit/task_cubit.dart';
import '../cubit/task_state.dart';
import '../widgets/priority_badge.dart';
import '../widgets/status_badge.dart';
import 'task_form_screen.dart';

/// Displays complete details and quick actions for a single task.
class TaskDetailScreen extends StatelessWidget {
  const TaskDetailScreen({required this.taskId, super.key});

  final String taskId;

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<TaskCubit, TaskState>(
      listenWhen: (previous, current) {
        final isTopRoute = ModalRoute.of(context)?.isCurrent ?? true;
        return isTopRoute &&
            current.actionErrorMessage != null &&
            current.actionErrorMessage != previous.actionErrorMessage;
      },
      listener: (context, state) {
        final error = state.actionErrorMessage;
        if (error == null) return;
        showAppSnackBar(context, error, isError: true);
        context.read<TaskCubit>().clearActionError();
      },
      builder: (context, state) {
        final task = state.tasks.where((item) => item.id == taskId).firstOrNull;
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
        final isBusy = state.busyTaskIds.contains(task.id);
        final isOverdue = task.isOverdue;

        return Scaffold(
          appBar: AppBar(
            title: const Text('Task details'),
            actions: [
              IconButton(
                key: const Key('detail_edit_button'),
                tooltip: 'Edit task',
                onPressed: isBusy ? null : () => _openEditForm(context, task),
                icon: const Icon(Icons.edit_outlined),
              ),
              IconButton(
                key: const Key('detail_delete_button'),
                tooltip: 'Delete task',
                onPressed: isBusy ? null : () => _confirmDelete(context, task),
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
                              valueColor: isOverdue ? colorScheme.error : null,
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
                            : () => context.read<TaskCubit>().toggleCompletion(
                                task.id,
                              ),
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
    );
  }

  Future<void> _openEditForm(BuildContext context, Task task) async {
    await Navigator.of(
      context,
    ).push<void>(MaterialPageRoute(builder: (_) => TaskFormScreen(task: task)));
  }

  Future<void> _confirmDelete(BuildContext context, Task task) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete task?',
      message: '"${task.title}" will be permanently removed.',
    );

    if (!confirmed || !context.mounted) return;

    final success = await context.read<TaskCubit>().deleteTask(task.id);
    if (success && context.mounted) {
      showAppSnackBar(context, 'Task deleted.');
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
