import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:taskmanagement/core/errors/app_exception.dart';
import 'package:taskmanagement/features/tasks/domain/entities/task.dart';
import 'package:taskmanagement/features/tasks/domain/entities/task_filters.dart';
import 'package:taskmanagement/features/tasks/domain/repositories/task_repository.dart';
import 'package:taskmanagement/features/tasks/presentation/cubit/task_cubit.dart';
import 'package:taskmanagement/features/tasks/presentation/cubit/task_state.dart';

import '../../../../helpers/test_tasks.dart';

class MockTaskRepository extends Mock implements TaskRepository {}

void main() {
  late MockTaskRepository repository;

  setUpAll(() {
    registerFallbackValue(buildTask());
  });

  setUp(() {
    repository = MockTaskRepository();
  });

  group('TaskCubit', () {
    test('initial state is empty and not loading', () async {
      final cubit = TaskCubit(repository);

      expect(cubit.state.status, TaskListStatus.initial);
      expect(cubit.state.tasks, isEmpty);
      expect(cubit.state.visibleTasks, isEmpty);
      expect(cubit.state.totalCount, 0);
      expect(cubit.state.errorMessage, isNull);
      expect(cubit.state.actionErrorMessage, isNull);

      await cubit.close();
    });

    blocTest<TaskCubit, TaskState>(
      'loads tasks successfully',
      build: () {
        final tasks = [
          buildTask(id: 'a', title: 'Write tests'),
          buildTask(id: 'b', title: 'Build UI'),
        ];
        when(() => repository.getTasks()).thenAnswer((_) async => tasks);
        return TaskCubit(repository);
      },
      act: (cubit) => cubit.loadTasks(),
      expect: () => [
        const TaskState(status: TaskListStatus.loading),
        TaskState(
          status: TaskListStatus.success,
          tasks: [
            buildTask(id: 'a', title: 'Write tests'),
            buildTask(id: 'b', title: 'Build UI'),
          ],
        ),
      ],
      verify: (_) {
        verify(() => repository.getTasks()).called(1);
      },
    );

    blocTest<TaskCubit, TaskState>(
      'returns an empty success state when storage is empty',
      build: () {
        when(() => repository.getTasks()).thenAnswer((_) async => []);
        return TaskCubit(repository);
      },
      act: (cubit) => cubit.loadTasks(),
      expect: () => [
        const TaskState(status: TaskListStatus.loading),
        const TaskState(status: TaskListStatus.success),
      ],
    );

    blocTest<TaskCubit, TaskState>(
      'emits an error state when loading fails',
      build: () {
        when(
          () => repository.getTasks(),
        ).thenThrow(const TaskStorageException('Could not load your tasks.'));
        return TaskCubit(repository);
      },
      act: (cubit) => cubit.loadTasks(),
      expect: () => [
        const TaskState(status: TaskListStatus.loading),
        const TaskState(
          status: TaskListStatus.failure,
          errorMessage: 'Could not load your tasks.',
        ),
      ],
    );

    blocTest<TaskCubit, TaskState>(
      'adds a new task',
      build: () {
        when(() => repository.addTask(any())).thenAnswer((_) async {});
        return TaskCubit(repository);
      },
      seed: () => const TaskState(status: TaskListStatus.success),
      act: (cubit) async {
        final result = await cubit.addTask(buildTask());
        expect(result, isTrue);
      },
      expect: () => [
        TaskState(status: TaskListStatus.success, tasks: [buildTask()]),
      ],
      verify: (_) {
        verify(() => repository.addTask(buildTask())).called(1);
      },
    );

    blocTest<TaskCubit, TaskState>(
      'updates an existing task',
      build: () {
        when(() => repository.updateTask(any())).thenAnswer((_) async {});
        return TaskCubit(repository);
      },
      seed: () => TaskState(
        status: TaskListStatus.success,
        tasks: [buildTask(id: 'a', title: 'Old title')],
      ),
      act: (cubit) async {
        final result = await cubit.updateTask(
          buildTask(id: 'a', title: 'New title'),
        );
        expect(result, isTrue);
      },
      expect: () => [
        TaskState(
          status: TaskListStatus.success,
          tasks: [buildTask(id: 'a', title: 'Old title')],
          busyTaskIds: const {'a'},
        ),
        TaskState(
          status: TaskListStatus.success,
          tasks: [buildTask(id: 'a', title: 'New title')],
        ),
      ],
    );

    blocTest<TaskCubit, TaskState>(
      'deletes a task',
      build: () {
        when(() => repository.deleteTask(any())).thenAnswer((_) async {});
        return TaskCubit(repository);
      },
      seed: () => TaskState(
        status: TaskListStatus.success,
        tasks: [
          buildTask(id: 'a'),
          buildTask(id: 'b', title: 'Second task'),
        ],
      ),
      act: (cubit) async {
        final result = await cubit.deleteTask('a');
        expect(result, isTrue);
      },
      expect: () => [
        TaskState(
          status: TaskListStatus.success,
          tasks: [
            buildTask(id: 'a'),
            buildTask(id: 'b', title: 'Second task'),
          ],
          busyTaskIds: const {'a'},
        ),
        TaskState(
          status: TaskListStatus.success,
          tasks: [buildTask(id: 'b', title: 'Second task')],
        ),
      ],
      verify: (_) {
        verify(() => repository.deleteTask('a')).called(1);
      },
    );

    blocTest<TaskCubit, TaskState>(
      'filters tasks by status',
      build: () => TaskCubit(repository),
      seed: () => TaskState(
        status: TaskListStatus.success,
        tasks: [
          buildTask(id: 'pending', title: 'Pending task'),
          buildTask(
            id: 'completed',
            title: 'Completed task',
            isCompleted: true,
          ),
        ],
      ),
      act: (cubit) => cubit.statusFilterChanged(StatusFilter.completed),
      verify: (cubit) {
        expect(cubit.state.statusFilter, StatusFilter.completed);
        expect(cubit.state.visibleTasks.map((task) => task.id), ['completed']);
      },
    );

    blocTest<TaskCubit, TaskState>(
      'filters tasks by priority',
      build: () => TaskCubit(repository),
      seed: () => TaskState(
        status: TaskListStatus.success,
        tasks: [
          buildTask(id: 'low', priority: Priority.low),
          buildTask(id: 'high', title: 'Urgent', priority: Priority.high),
        ],
      ),
      act: (cubit) => cubit.priorityFilterChanged(PriorityFilter.high),
      verify: (cubit) {
        expect(cubit.state.priorityFilter, PriorityFilter.high);
        expect(cubit.state.visibleTasks.map((task) => task.id), ['high']);
      },
    );

    blocTest<TaskCubit, TaskState>(
      'searches tasks by title',
      build: () => TaskCubit(repository),
      seed: () => TaskState(
        status: TaskListStatus.success,
        tasks: [
          buildTask(id: 'a', title: 'Grocery shopping'),
          buildTask(id: 'b', title: 'Write report'),
        ],
      ),
      act: (cubit) => cubit.searchChanged('grocery'),
      verify: (cubit) {
        expect(cubit.state.searchQuery, 'grocery');
        expect(cubit.state.visibleTasks.map((task) => task.id), ['a']);
      },
    );

    blocTest<TaskCubit, TaskState>(
      'combines search and filters',
      build: () => TaskCubit(repository),
      seed: () => TaskState(
        status: TaskListStatus.success,
        tasks: [
          buildTask(id: 'a', title: 'Grocery shopping', priority: Priority.low),
          buildTask(
            id: 'b',
            title: 'Grocery delivery',
            priority: Priority.high,
          ),
          buildTask(id: 'c', title: 'Write report', priority: Priority.high),
        ],
      ),
      act: (cubit) {
        cubit.searchChanged('grocery');
        cubit.priorityFilterChanged(PriorityFilter.high);
        cubit.statusFilterChanged(StatusFilter.pending);
      },
      verify: (cubit) {
        expect(cubit.state.visibleTasks.map((task) => task.id), ['b']);
      },
    );

    blocTest<TaskCubit, TaskState>(
      'marks a task as completed',
      build: () {
        when(() => repository.updateTask(any())).thenAnswer((_) async {});
        return TaskCubit(repository);
      },
      seed: () => TaskState(
        status: TaskListStatus.success,
        tasks: [buildTask(id: 'a')],
      ),
      act: (cubit) async {
        final result = await cubit.toggleCompletion('a');
        expect(result, isTrue);
      },
      expect: () => [
        TaskState(
          status: TaskListStatus.success,
          tasks: [buildTask(id: 'a')],
          busyTaskIds: const {'a'},
        ),
        TaskState(
          status: TaskListStatus.success,
          tasks: [buildTask(id: 'a', isCompleted: true)],
        ),
      ],
      verify: (_) {
        verify(
          () => repository.updateTask(buildTask(id: 'a', isCompleted: true)),
        ).called(1);
      },
    );

    blocTest<TaskCubit, TaskState>(
      'reports an error when adding a task fails',
      build: () {
        when(
          () => repository.addTask(any()),
        ).thenThrow(const TaskStorageException('Could not create the task.'));
        return TaskCubit(repository);
      },
      seed: () => const TaskState(status: TaskListStatus.success),
      act: (cubit) async {
        final result = await cubit.addTask(buildTask());
        expect(result, isFalse);
      },
      expect: () => [
        const TaskState(
          status: TaskListStatus.success,
          actionErrorMessage: 'Could not create the task.',
        ),
      ],
    );

    blocTest<TaskCubit, TaskState>(
      'rejects blank title via domain validation before touching repository',
      build: () => TaskCubit(repository),
      seed: () => const TaskState(status: TaskListStatus.success),
      act: (cubit) async {
        final result = await cubit.addTask(buildTask(title: '   '));
        expect(result, isFalse);
      },
      expect: () => [
        const TaskState(
          status: TaskListStatus.success,
          actionErrorMessage: 'Title is required.',
        ),
      ],
      verify: (_) {
        verifyNever(() => repository.addTask(any()));
      },
    );

    blocTest<TaskCubit, TaskState>(
      'reports an error when updating a missing or failing task',
      build: () {
        when(
          () => repository.updateTask(any()),
        ).thenThrow(const TaskStorageException('Could not update the task.'));
        return TaskCubit(repository);
      },
      seed: () => TaskState(
        status: TaskListStatus.success,
        tasks: [buildTask(id: 'a')],
      ),
      act: (cubit) async {
        expect(await cubit.updateTask(buildTask(id: 'missing')), isFalse);
        expect(
          await cubit.updateTask(buildTask(id: 'a', title: 'Updated')),
          isFalse,
        );
      },
      verify: (cubit) {
        expect(cubit.state.actionErrorMessage, 'Could not update the task.');
        expect(cubit.state.tasks.single.title, 'Prepare project proposal');
        expect(cubit.state.busyTaskIds, isEmpty);
      },
    );

    blocTest<TaskCubit, TaskState>(
      'reports an error when deleting a failing task and preserves existing tasks',
      build: () {
        when(
          () => repository.deleteTask(any()),
        ).thenThrow(const TaskStorageException('Could not delete the task.'));
        return TaskCubit(repository);
      },
      seed: () => TaskState(
        status: TaskListStatus.success,
        tasks: [buildTask(id: 'a')],
      ),
      act: (cubit) async {
        expect(await cubit.deleteTask('missing'), isFalse);
        expect(await cubit.deleteTask('a'), isFalse);
      },
      verify: (cubit) {
        expect(cubit.state.actionErrorMessage, 'Could not delete the task.');
        expect(cubit.state.tasks, hasLength(1));
        expect(cubit.state.busyTaskIds, isEmpty);
      },
    );

    blocTest<TaskCubit, TaskState>(
      'toggles a completed task back to pending',
      build: () {
        when(() => repository.updateTask(any())).thenAnswer((_) async {});
        return TaskCubit(repository);
      },
      seed: () => TaskState(
        status: TaskListStatus.success,
        tasks: [buildTask(id: 'a', isCompleted: true)],
      ),
      act: (cubit) async {
        expect(await cubit.toggleCompletion('a'), isTrue);
      },
      verify: (cubit) {
        expect(cubit.state.tasks.single.isCompleted, isFalse);
      },
    );

    blocTest<TaskCubit, TaskState>(
      'preserves existing tasks and emits action error when refresh fails',
      build: () {
        when(
          () => repository.getTasks(),
        ).thenThrow(const TaskStorageException('Could not refresh tasks.'));
        return TaskCubit(repository);
      },
      seed: () => TaskState(
        status: TaskListStatus.success,
        tasks: [buildTask(id: 'a')],
      ),
      act: (cubit) => cubit.refresh(),
      expect: () => [
        TaskState(
          status: TaskListStatus.success,
          tasks: [buildTask(id: 'a')],
          isRefreshing: true,
        ),
        TaskState(
          status: TaskListStatus.success,
          tasks: [buildTask(id: 'a')],
          actionErrorMessage: 'Could not refresh tasks.',
        ),
      ],
    );

    blocTest<TaskCubit, TaskState>(
      'resets active filters when the final task is deleted',
      build: () {
        when(() => repository.deleteTask(any())).thenAnswer((_) async {});
        return TaskCubit(repository);
      },
      seed: () => TaskState(
        status: TaskListStatus.success,
        tasks: [buildTask(id: 'a', title: 'Only task')],
        searchQuery: 'Only',
        statusFilter: StatusFilter.pending,
        priorityFilter: PriorityFilter.high,
      ),
      act: (cubit) => cubit.deleteTask('a'),
      verify: (cubit) {
        expect(cubit.state.tasks, isEmpty);
        expect(cubit.state.searchQuery, isEmpty);
        expect(cubit.state.statusFilter, StatusFilter.all);
        expect(cubit.state.priorityFilter, PriorityFilter.all);
      },
    );

    test('prevents overlapping updates on the same task id', () async {
      final completer = Completer<void>();
      when(
        () => repository.updateTask(any()),
      ).thenAnswer((_) => completer.future);

      final cubit = TaskCubit(repository);
      when(
        () => repository.getTasks(),
      ).thenAnswer((_) async => [buildTask(id: 'a', title: 'Initial')]);
      await cubit.loadTasks();

      final firstUpdate = cubit.updateTask(buildTask(id: 'a', title: 'First'));
      final secondUpdate = cubit.updateTask(
        buildTask(id: 'a', title: 'Second'),
      );

      completer.complete();

      expect(await firstUpdate, isTrue);
      expect(await secondUpdate, isFalse);
      expect(cubit.state.tasks.single.title, 'First');
      verify(() => repository.updateTask(any())).called(1);

      await cubit.close();
    });

    test(
      'sorts visibleTasks by dueDate, priority and recent with pending first',
      () async {
        final cubit = TaskCubit(repository);
        when(() => repository.getTasks()).thenAnswer(
          (_) async => [
            buildTask(
              id: 'done',
              priority: Priority.high,
              dueDate: DateTime(2026, 1, 1),
              isCompleted: true,
              createdAt: DateTime(2026, 1, 5),
            ),
            buildTask(
              id: 'later-high',
              priority: Priority.high,
              dueDate: DateTime(2026, 1, 10),
              createdAt: DateTime(2026, 1, 2),
            ),
            buildTask(
              id: 'soon-low',
              priority: Priority.low,
              dueDate: DateTime(2026, 1, 3),
              createdAt: DateTime(2026, 1, 4),
            ),
          ],
        );
        await cubit.loadTasks();

        expect(cubit.state.visibleTasks.map((task) => task.id), [
          'soon-low',
          'later-high',
          'done',
        ]);

        cubit.sortChanged(SortOption.priority);
        expect(cubit.state.visibleTasks.map((task) => task.id), [
          'later-high',
          'soon-low',
          'done',
        ]);

        cubit.sortChanged(SortOption.recent);
        expect(cubit.state.visibleTasks.map((task) => task.id), [
          'soon-low',
          'later-high',
          'done',
        ]);

        await cubit.close();
      },
    );

    test(
      'saveTask creates new tasks with generated id and updates existing tasks',
      () async {
        when(() => repository.addTask(any())).thenAnswer((_) async {});
        when(() => repository.updateTask(any())).thenAnswer((_) async {});

        final fixedNow = DateTime(2026, 12, 12, 10, 30);
        final cubit = TaskCubit(
          repository,
          idGenerator: () => 'generated-1',
          clock: () => fixedNow,
        );

        final created = await cubit.saveTask(
          title: '  New task  ',
          description: '  Notes  ',
          priority: Priority.high,
          dueDate: DateTime(2026, 12, 20, 15, 45),
        );
        expect(created, isTrue);
        expect(cubit.state.tasks.single.id, 'generated-1');
        expect(cubit.state.tasks.single.title, 'New task');
        expect(cubit.state.tasks.single.description, 'Notes');
        expect(cubit.state.tasks.single.dueDate, DateTime(2026, 12, 20));
        expect(cubit.state.tasks.single.createdAt, fixedNow);

        final updated = await cubit.saveTask(
          existingTask: cubit.state.tasks.single,
          title: 'Edited task',
          description: 'Updated notes',
          priority: Priority.low,
          dueDate: DateTime(2026, 12, 25, 8),
        );
        expect(updated, isTrue);
        expect(cubit.state.tasks.single.id, 'generated-1');
        expect(cubit.state.tasks.single.title, 'Edited task');
        expect(cubit.state.tasks.single.priority, Priority.low);
        expect(cubit.state.tasks.single.dueDate, DateTime(2026, 12, 25));

        await cubit.close();
      },
    );

    test(
      'saveTask creates new tasks with generated id and updates existing tasks',
      () async {
        when(() => repository.addTask(any())).thenAnswer((_) async {});
        when(() => repository.updateTask(any())).thenAnswer((_) async {});

        final fixedNow = DateTime(2026, 12, 12, 10, 30);
        final cubit = TaskCubit(
          repository,
          idGenerator: () => 'generated-1',
          clock: () => fixedNow,
        );

        final created = await cubit.saveTask(
          title: '  New task  ',
          description: '  Notes  ',
          priority: Priority.high,
          dueDate: DateTime(2026, 12, 20, 15, 45),
        );
        expect(created, isTrue);
        expect(cubit.state.tasks.single.id, 'generated-1');
        expect(cubit.state.tasks.single.title, 'New task');
        expect(cubit.state.tasks.single.description, 'Notes');
        expect(cubit.state.tasks.single.dueDate, DateTime(2026, 12, 20));
        expect(cubit.state.tasks.single.createdAt, fixedNow);

        final updated = await cubit.saveTask(
          existingTask: cubit.state.tasks.single,
          title: 'Edited task',
          description: 'Updated notes',
          priority: Priority.low,
          dueDate: DateTime(2026, 12, 25, 8),
        );
        expect(updated, isTrue);
        expect(cubit.state.tasks.single.id, 'generated-1');
        expect(cubit.state.tasks.single.title, 'Edited task');
        expect(cubit.state.tasks.single.priority, Priority.low);
        expect(cubit.state.tasks.single.dueDate, DateTime(2026, 12, 25));

        await cubit.close();
      },
    );

    test('clears filters', () async {
      final cubit = TaskCubit(repository)
        ..searchChanged('report')
        ..statusFilterChanged(StatusFilter.completed)
        ..priorityFilterChanged(PriorityFilter.high)
        ..clearFilters();

      expect(cubit.state.searchQuery, isEmpty);
      expect(cubit.state.statusFilter, StatusFilter.all);
      expect(cubit.state.priorityFilter, PriorityFilter.all);

      await cubit.close();
    });
  });
}
