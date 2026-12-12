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
    test('initial state is empty and not loading', () {
      final cubit = TaskCubit(repository);

      expect(cubit.state.status, TaskListStatus.initial);
      expect(cubit.state.tasks, isEmpty);
      expect(cubit.state.visibleTasks, isEmpty);
      expect(cubit.state.totalCount, 0);
      expect(cubit.state.errorMessage, isNull);

      cubit.close();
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
        when(() => repository.getTasks()).thenThrow(
          const TaskStorageException('Could not load your tasks.'),
        );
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
        TaskState(
          status: TaskListStatus.success,
          tasks: [buildTask()],
        ),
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
          buildTask(id: 'b', title: 'Grocery delivery', priority: Priority.high),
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
          tasks: [buildTask(id: 'a', isCompleted: true)],
        ),
      ],
      verify: (_) {
        verify(
          () => repository.updateTask(
            buildTask(id: 'a', isCompleted: true),
          ),
        ).called(1);
      },
    );

    blocTest<TaskCubit, TaskState>(
      'reports an error when adding a task fails',
      build: () {
        when(() => repository.addTask(any())).thenThrow(
          const TaskStorageException('Could not create the task.'),
        );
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
          errorMessage: 'Could not create the task.',
        ),
      ],
    );

    test('clears filters', () {
      final cubit = TaskCubit(repository)
        ..searchChanged('report')
        ..statusFilterChanged(StatusFilter.completed)
        ..priorityFilterChanged(PriorityFilter.high)
        ..clearFilters();

      expect(cubit.state.searchQuery, isEmpty);
      expect(cubit.state.statusFilter, StatusFilter.all);
      expect(cubit.state.priorityFilter, PriorityFilter.all);

      cubit.close();
    });
  });
}
