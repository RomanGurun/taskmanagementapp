import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskmanagement/core/errors/app_exception.dart';
import 'package:taskmanagement/core/theme/app_theme.dart';
import 'package:taskmanagement/core/theme/theme_cubit.dart';
import 'package:taskmanagement/features/tasks/domain/entities/task.dart';
import 'package:taskmanagement/features/tasks/domain/entities/task_filters.dart';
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
  FakeTaskRepository repository, {
  ThemeCubit? themeCubit,
}) async {
  _setTestSurface(tester);

  final cubit = TaskCubit(repository);
  final effectiveThemeCubit = themeCubit ?? ThemeCubit();
  addTearDown(cubit.close);
  if (themeCubit == null) {
    addTearDown(effectiveThemeCubit.close);
  }

  await cubit.loadTasks();

  await tester.pumpWidget(
    MultiBlocProvider(
      providers: [
        BlocProvider<TaskCubit>.value(value: cubit),
        BlocProvider<ThemeCubit>.value(value: effectiveThemeCubit),
      ],
      child: BlocBuilder<ThemeCubit, ThemeMode>(
        builder: (context, themeMode) {
          return MaterialApp(
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: themeMode,
            home: const TaskListScreen(),
          );
        },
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
    testWidgets(
      'renders tasks with titles, priorities, statuses and overdue badge',
      (tester) async {
        final now = DateTime.now();
        final repository = FakeTaskRepository([
          buildTask(
            id: 'a',
            title: 'Buy groceries',
            priority: Priority.low,
            dueDate: now.subtract(const Duration(days: 1)),
          ),
          buildTask(
            id: 'b',
            title: 'Finish report',
            priority: Priority.high,
            dueDate: now.subtract(const Duration(days: 2)),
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
        expect(find.text('Pending'), findsWidgets);
        expect(find.text('Completed'), findsWidgets);
        expect(find.text('Overdue'), findsOneWidget);
      },
    );

    testWidgets('renders the empty state when there are no tasks', (
      tester,
    ) async {
      await _pumpTaskList(tester, FakeTaskRepository());

      expect(find.byKey(const Key('empty_tasks_state')), findsOneWidget);
      expect(find.text('No tasks yet'), findsOneWidget);
    });

    testWidgets('renders load error message and recovers on retry', (
      tester,
    ) async {
      final repository = FakeTaskRepository([
        buildTask(id: 'a', title: 'Recovered task'),
      ])..failure = const TaskStorageException('Storage offline');

      await _pumpTaskList(tester, repository);

      expect(find.text('Could not load tasks'), findsOneWidget);
      expect(find.text('Storage offline'), findsOneWidget);

      repository.failure = null;
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();

      expect(find.text('Recovered task'), findsOneWidget);
    });

    testWidgets('filters tasks by status', (tester) async {
      final repository = FakeTaskRepository([
        buildTask(id: 'a', title: 'Pending task'),
        buildTask(id: 'b', title: 'Completed task', isCompleted: true),
      ]);

      await _pumpTaskList(tester, repository);

      await tester.tap(find.byKey(const ValueKey('status_filter_completed')));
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

    testWidgets('changes sorting via sort menu', (tester) async {
      final repository = FakeTaskRepository([
        buildTask(id: 'a', title: 'Low due soon', priority: Priority.low),
        buildTask(id: 'b', title: 'High due later', priority: Priority.high),
      ]);

      final cubit = await _pumpTaskList(tester, repository);

      await tester.tap(find.byKey(const Key('sort_button')));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey('filter_option_SortOption.priority')),
      );
      await tester.pumpAndSettle();

      expect(cubit.state.sortOption, SortOption.priority);
    });

    testWidgets('toggles dark mode from app bar', (tester) async {
      final themeCubit = ThemeCubit();
      addTearDown(themeCubit.close);

      await _pumpTaskList(tester, FakeTaskRepository(), themeCubit: themeCubit);

      expect(themeCubit.isDarkMode, isFalse);

      await tester.tap(find.byKey(const Key('theme_toggle_button')));
      await tester.pumpAndSettle();

      expect(themeCubit.isDarkMode, isTrue);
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

    testWidgets('unfocuses search field when tapping outside', (tester) async {
      final repository = FakeTaskRepository([
        buildTask(id: 'a', title: 'Grocery shopping'),
      ]);

      await _pumpTaskList(tester, repository);

      await tester.tap(find.byKey(const Key('task_search_field')));
      await tester.pumpAndSettle();

      final editableText = tester.widget<EditableText>(
        find.descendant(
          of: find.byKey(const Key('task_search_field')),
          matching: find.byType(EditableText),
        ),
      );
      expect(editableText.focusNode.hasFocus, isTrue);

      await tester.tap(find.text('My Tasks'));
      await tester.pumpAndSettle();
      expect(editableText.focusNode.hasFocus, isFalse);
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

    testWidgets('creates a task end-to-end from the list screen', (
      tester,
    ) async {
      final repository = FakeTaskRepository();
      await _pumpTaskList(tester, repository);

      await tester.tap(find.byKey(const Key('add_task_fab')));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('task_title_field')),
        'Submit assignment',
      );
      await tester.enterText(
        find.byKey(const Key('task_description_field')),
        'Push final code and README.',
      );
      await tester.tap(find.text('High'));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('task_due_date_field')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      final saveButton = find.byKey(const Key('save_task_button'));
      await tester.ensureVisible(saveButton);
      await tester.tap(saveButton);
      await tester.pumpAndSettle();

      expect(find.text('Submit assignment'), findsOneWidget);
      expect(repository.tasks, hasLength(1));
      expect(repository.tasks.single.priority, Priority.high);
    });

    testWidgets('edits an existing task from the card edit button', (
      tester,
    ) async {
      final repository = FakeTaskRepository([
        buildTask(id: 'a', title: 'Initial title'),
      ]);
      await _pumpTaskList(tester, repository);

      await tester.tap(find.byKey(const ValueKey('task_edit_a')));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('task_title_field')),
        'Updated task title',
      );
      final saveButton = find.byKey(const Key('save_task_button'));
      await tester.ensureVisible(saveButton);
      await tester.tap(saveButton);
      await tester.pumpAndSettle();

      expect(find.text('Updated task title'), findsOneWidget);
      expect(repository.tasks.single.title, 'Updated task title');
    });

    testWidgets('asks for confirmation before deleting a task', (tester) async {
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
