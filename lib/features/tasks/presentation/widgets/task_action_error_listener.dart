import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/widgets/app_snackbar.dart';
import '../cubit/task_cubit.dart';
import '../cubit/task_state.dart';

/// Displays transient task-action error SnackBars only on the active route.
class TaskActionErrorListener extends StatelessWidget {
  const TaskActionErrorListener({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return BlocListener<TaskCubit, TaskState>(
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
      child: child,
    );
  }
}

