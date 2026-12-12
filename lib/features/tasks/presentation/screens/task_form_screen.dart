import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/utils/date_formatter.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../domain/entities/task.dart';
import '../cubit/task_cubit.dart';
import '../cubit/task_state.dart';

/// Shared create/edit form.
class TaskFormScreen extends StatefulWidget {
  const TaskFormScreen({this.task, super.key});

  final Task? task;

  bool get isEditing => task != null;

  @override
  State<TaskFormScreen> createState() => _TaskFormScreenState();
}

class _TaskFormScreenState extends State<TaskFormScreen> {
  static const Uuid _uuid = Uuid();

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _dueDateController;

  late Priority _priority;
  DateTime? _dueDate;
  bool _isSaving = false;

  bool get _isSelectedDateInPast {
    final dueDate = _dueDate;
    if (dueDate == null) return false;
    return dateOnly(dueDate).isBefore(dateOnly(DateTime.now()));
  }

  @override
  void initState() {
    super.initState();
    final task = widget.task;

    _titleController = TextEditingController(text: task?.title ?? '');
    _descriptionController = TextEditingController(
      text: task?.description ?? '',
    );
    _dueDate = task?.dueDate;
    _dueDateController = TextEditingController(
      text: task == null ? '' : formatDate(task.dueDate),
    );
    _priority = task?.priority ?? Priority.medium;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _dueDateController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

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
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.isEditing ? 'Edit task' : 'New task'),
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 620),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        widget.isEditing
                            ? 'Update the details of this task.'
                            : 'Fill in the details to create a new task.',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 20),
                      TextFormField(
                        key: const Key('task_title_field'),
                        controller: _titleController,
                        textInputAction: TextInputAction.next,
                        textCapitalization: TextCapitalization.sentences,
                        maxLength: Task.maxTitleLength,
                        decoration: const InputDecoration(
                          labelText: 'Task title',
                          hintText: 'e.g. Finish the Flutter assignment',
                          counterText: '',
                        ),
                        validator: (value) {
                          final title = value?.trim() ?? '';
                          if (title.isEmpty) return 'Title is required.';
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        key: const Key('task_description_field'),
                        controller: _descriptionController,
                        minLines: 3,
                        maxLines: 5,
                        maxLength: Task.maxDescriptionLength,
                        textCapitalization: TextCapitalization.sentences,
                        decoration: const InputDecoration(
                          labelText: 'Description (optional)',
                          hintText: 'Add a few notes about this task',
                          alignLabelWithHint: true,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Priority',
                        style: theme.textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      SegmentedButton<Priority>(
                        key: const Key('priority_selector'),
                        segments: [
                          for (final priority in Priority.values)
                            ButtonSegment<Priority>(
                              value: priority,
                              label: Text(priority.label),
                            ),
                        ],
                        selected: {_priority},
                        showSelectedIcon: false,
                        onSelectionChanged: (selection) {
                          setState(() => _priority = selection.first);
                        },
                      ),
                      const SizedBox(height: 20),
                      TextFormField(
                        key: const Key('task_due_date_field'),
                        controller: _dueDateController,
                        readOnly: true,
                        onTap: _pickDueDate,
                        decoration: const InputDecoration(
                          labelText: 'Due date',
                          hintText: 'Select a due date',
                          suffixIcon: Icon(Icons.calendar_month_rounded),
                        ),
                        validator: (_) {
                          if (_dueDate == null) return 'Due date is required.';
                          return null;
                        },
                      ),
                      if (_isSelectedDateInPast) ...[
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Icon(
                              Icons.info_outline_rounded,
                              size: 16,
                              color: theme.colorScheme.error,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                'This date is in the past — the task will be marked overdue.',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.error,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 28),
                      FilledButton.icon(
                        key: const Key('save_task_button'),
                        onPressed: _isSaving ? null : _saveTask,
                        icon: _isSaving
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.check_rounded),
                        label: Text(
                          widget.isEditing ? 'Save changes' : 'Save task',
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
        ),
      ),
    );
  }

  Future<void> _pickDueDate() async {
    final now = DateTime.now();
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: _dueDate ?? now,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      helpText: 'Select due date',
    );

    if (pickedDate == null) return;

    setState(() {
      _dueDate = pickedDate;
      _dueDateController.text = formatDate(pickedDate);
    });
  }

  Future<void> _saveTask() async {
    if (!_formKey.currentState!.validate()) return;

    final dueDate = _dueDate;
    if (dueDate == null) return;

    setState(() => _isSaving = true);

    final task = Task(
      id: widget.task?.id ?? _uuid.v4(),
      title: _titleController.text.trim(),
      description: _descriptionController.text.trim(),
      priority: _priority,
      dueDate: dateOnly(dueDate),
      isCompleted: widget.task?.isCompleted ?? false,
      createdAt: widget.task?.createdAt ?? DateTime.now(),
    );

    final cubit = context.read<TaskCubit>();
    final success = widget.isEditing
        ? await cubit.updateTask(task)
        : await cubit.addTask(task);

    if (!mounted) return;

    if (!success) {
      setState(() => _isSaving = false);
      return;
    }

    showAppSnackBar(
      context,
      widget.isEditing ? 'Task updated.' : 'Task created.',
    );
    Navigator.of(context).pop();
  }
}
