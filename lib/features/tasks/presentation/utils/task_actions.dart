import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../domain/entities/task.dart';
import '../cubit/task_cubit.dart';
import '../screens/task_detail_screen.dart';
import '../screens/task_form_screen.dart';

Future<void> openTaskDetail(BuildContext context, Task task) {
  return Navigator.of(context).push<void>(
    MaterialPageRoute(builder: (_) => TaskDetailScreen(taskId: task.id)),
  );
}

Future<void> openTaskForm(BuildContext context, {Task? task}) {
  return Navigator.of(
    context,
  ).push<void>(MaterialPageRoute(builder: (_) => TaskFormScreen(task: task)));
}

/// Prompts for confirmation, deletes [task], and shows feedback on success.
Future<bool> confirmAndDeleteTask(BuildContext context, Task task) async {
  final confirmed = await showConfirmDialog(
    context,
    title: 'Delete task?',
    message: '"${task.title}" will be permanently removed.',
  );

  if (!confirmed || !context.mounted) return false;

  final success = await context.read<TaskCubit>().deleteTask(task.id);
  if (success && context.mounted) {
    showAppSnackBar(context, 'Task deleted.');
  }

  return success;
}
