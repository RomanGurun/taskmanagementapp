import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskmanagement/core/theme/app_theme.dart';
import 'package:taskmanagement/core/theme/theme_cubit.dart';
import 'package:taskmanagement/features/tasks/domain/entities/task.dart';
import 'package:taskmanagement/features/tasks/presentation/cubit/task_cubit.dart';
import 'package:taskmanagement/features/tasks/presentation/screens/task_form_screen.dart';
import 'package:taskmanagement/features/tasks/presentation/screens/task_list_screen.dart';

import '../../../../helpers/fake_task_repository.dart';
import '../../../../helpers/test_tasks.dart';

void _setTestSurface(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Future<TaskCubit> _pumpTaskList(
  WidgetTester tester,
  FakeTaskRepository repository,
) async {
  _setTestSurface(tester);

  final cubit = TaskCubit(repository)..loadTasks();
  addTearDown(cubit.close);

  await tester.pumpWidget(
    MultiBlocProvider(
      providers: [
        BlocProvider<TaskCubit>.value(value: cubit),
        BlocProvider<ThemeCubit>(create: (_) => ThemeCubit()),
      ],
      child: MaterialApp(
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        home: const TaskListScreen(),
      ),
    ),
  );
  await tester.pumpAndSettle();

  return cubit;
}

Future<TaskCubit> _pumpTaskForm(
  WidgetTester tester, {
  Task? task,
  FakeTaskRepository? repository,
}) async {
  _setTestSurface(tester);

  final cubit = TaskCubit(repository ?? FakeTaskRepository());
  addTearDown(cubit.close);

  await tester.pumpWidget(
    BlocProvider<TaskCubit>.value(
      value: cubit,
      child: MaterialApp(
        theme: AppTheme.light,
        home: TaskFormScreen(task: task),
      ),
    ),
  );
  await tester.pumpAndSettle();

  return cubit;
}

void main() {
  group('Task list screen', () {
    testWidgets('renders tasks with titles, priorities and checkboxes',
        (tester) async {
      final repository = FakeTaskRepository([
        buildTask(
          id: 'a',
          title: 'Buy groceries',
          priority: Priority.low,
        ),
        buildTask(
          id: 'b',
          title: 'Finish report',
          priority: Priority.high,
          isCompleted: true,
        ),
      ]);

      await _pumpTaskList(tester, repository);

      expect(find.text('Buy groceries'), findsOneWidget);
      expect(find.text('Finish report'), findsOneWidget);
      expect(find.byKey(const ValueKey('task_checkbox_a')), findsOneWidget);
      expect(find.byKey(const ValueKey('task_checkbox_b')), findsOneWidget);
      expect(find.text('High'), findsOneWidget);
      expect(find.text('Low'), findsOneWidget);
    });

    testWidgets('renders the empty state when there are no tasks',
        (tester) async {
      await _pumpTaskList(tester, FakeTaskRepository());

      expect(find.byKey(const Key('empty_tasks_state')), findsOneWidget);
      expect(find.text('No tasks yet'), findsOneWidget);
    });

    testWidgets('filters tasks by status', (tester) async {
      final repository = FakeTaskRepository([
        buildTask(id: 'a', title: 'Pending task'),
        buildTask(id: 'b', title: 'Completed task', isCompleted: true),
      ]);

      await _pumpTaskList(tester, repository);

      await tester.tap(
        find.byKey(const ValueKey('status_filter_completed')),
      );
      await tester.pumpAndSettle();

      expect(find.text('Completed task'), findsOneWidget);
      expect(find.text('Pending task'), findsNothing);
    });

    testWidgets('filters tasks by priority', (tester) async {
      final repository = FakeTaskRepository([
        buildTask(id: 'a', title: 'Low task', priority: Priority.low),
        buildTask(id: 'b', title: 'High task', priority: Priority.high),
      ]);

      await _pumpTaskList(tester, repository);

      await tester.tap(find.byKey(const Key('priority_filter_button')));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey('filter_option_PriorityFilter.high')),
      );
      await tester.pumpAndSettle();

      expect(find.text('High task'), findsOneWidget);
      expect(find.text('Low task'), findsNothing);
    });

    testWidgets('searches tasks by title', (tester) async {
      final repository = FakeTaskRepository([
        buildTask(id: 'a', title: 'Grocery shopping'),
        buildTask(id: 'b', title: 'Write report'),
      ]);

      await _pumpTaskList(tester, repository);

      await tester.enterText(
        find.byKey(const Key('task_search_field')),
        'grocery',
      );
      await tester.pumpAndSettle();

      expect(find.text('Grocery shopping'), findsOneWidget);
      expect(find.text('Write report'), findsNothing);
    });

    testWidgets('shows a no-results state and clears filters', (tester) async {
      final repository = FakeTaskRepository([
        buildTask(id: 'a', title: 'Grocery shopping'),
      ]);

      await _pumpTaskList(tester, repository);

      await tester.enterText(
        find.byKey(const Key('task_search_field')),
        'not found',
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('empty_filtered_state')), findsOneWidget);

      await tester.tap(find.text('Clear filters'));
      await tester.pumpAndSettle();

      expect(find.text('Grocery shopping'), findsOneWidget);
    });

    testWidgets('marks a task as completed', (tester) async {
      final task = buildTask(id: 'a', title: 'Buy groceries');
      final repository = FakeTaskRepository([task]);

      final cubit = await _pumpTaskList(tester, repository);

      final checkboxFinder = find.byKey(const ValueKey('task_checkbox_a'));
      expect(tester.widget<Checkbox>(checkboxFinder).value, isFalse);

      await tester.tap(checkboxFinder);
      await tester.pumpAndSettle();

      expect(cubit.state.tasks.single.isCompleted, isTrue);
      expect(repository.tasks.single.isCompleted, isTrue);
      expect(tester.widget<Checkbox>(checkboxFinder).value, isTrue);
    });

    testWidgets('asks for confirmation before deleting a task',
        (tester) async {
      final repository = FakeTaskRepository([
        buildTask(id: 'a', title: 'Buy groceries'),
      ]);

      final cubit = await _pumpTaskList(tester, repository);

      final deleteButton = find.byKey(const ValueKey('task_delete_a'));

      await tester.tap(deleteButton);
      await tester.pumpAndSettle();

      expect(find.text('Delete task?'), findsOneWidget);

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(find.text('Buy groceries'), findsOneWidget);
      expect(cubit.state.tasks, hasLength(1));

      await tester.tap(deleteButton);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();

      expect(cubit.state.tasks, isEmpty);
      expect(find.byKey(const Key('empty_tasks_state')), findsOneWidget);
    });
  });

  group('Task form screen', () {
    testWidgets('validates required fields', (tester) async {
      await _pumpTaskForm(tester);

      final saveButton = find.byKey(const Key('save_task_button'));
      await tester.ensureVisible(saveButton);
      await tester.pumpAndSettle();
      await tester.tap(saveButton);
      await tester.pumpAndSettle();

      expect(find.text('Title is required.'), findsOneWidget);
      expect(find.text('Due date is required.'), findsOneWidget);
    });

    testWidgets('pre-fills the form when editing', (tester) async {
      final task = buildTask(
        title: 'Existing task',
        description: 'Existing description',
        priority: Priority.high,
      );

      await _pumpTaskForm(tester, task: task);

      expect(find.text('Edit task'), findsOneWidget);

      final titleField = tester.widget<TextFormField>(
        find.byKey(const Key('task_title_field')),
      );
      final descriptionField = tester.widget<TextFormField>(
        find.byKey(const Key('task_description_field')),
      );
      final dueDateField = tester.widget<TextFormField>(
        find.byKey(const Key('task_due_date_field')),
      );

      expect(titleField.controller?.text, 'Existing task');
      expect(descriptionField.controller?.text, 'Existing description');
      expect(dueDateField.controller?.text, isNotEmpty);
    });
  });
}
