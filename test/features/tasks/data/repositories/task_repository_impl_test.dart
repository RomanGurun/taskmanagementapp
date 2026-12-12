import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:mocktail/mocktail.dart';
import 'package:taskmanagement/core/errors/app_exception.dart';
import 'package:taskmanagement/features/tasks/data/datasources/hive_task_local_data_source.dart';
import 'package:taskmanagement/features/tasks/data/datasources/task_local_data_source.dart';
import 'package:taskmanagement/features/tasks/data/models/task_model.dart';
import 'package:taskmanagement/features/tasks/data/repositories/task_repository_impl.dart';
import 'package:taskmanagement/features/tasks/domain/entities/task.dart';
import 'package:taskmanagement/features/tasks/domain/repositories/task_repository.dart';

import '../../../../helpers/test_tasks.dart';

class MockTaskLocalDataSource extends Mock implements TaskLocalDataSource {}

void main() {
  late Directory tempDir;
  late Box<dynamic> box;
  late String boxName;
  late TaskRepository repository;
  var boxCounter = 0;

  setUpAll(() async {
    registerFallbackValue(TaskModel.fromEntity(buildTask()));
    tempDir = await Directory.systemTemp.createTemp('task_repository_test_');
    Hive.init(tempDir.path);
  });

  setUp(() async {
    boxName = 'tasks_test_${boxCounter++}';
    box = await Hive.openBox<dynamic>(boxName);
    repository = TaskRepositoryImpl(HiveTaskLocalDataSource(box));
  });

  tearDown(() async {
    await box.deleteFromDisk();
  });

  tearDownAll(() async {
    await Hive.close();
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  group('TaskRepositoryImpl with Hive', () {
    test('returns an empty list when storage is empty', () async {
      expect(await repository.getTasks(), isEmpty);
    });

    test('adds a task and fetches it back', () async {
      final task = buildTask(
        id: 'a',
        title: 'Write repository tests',
        description: 'Cover all CRUD operations.',
        priority: Priority.high,
        dueDate: DateTime(2030, 5, 10),
      );

      await repository.addTask(task);

      final tasks = await repository.getTasks();
      expect(tasks, hasLength(1));
      expect(tasks.single, task);
      expect(tasks.single.priority, Priority.high);
      expect(tasks.single.dueDate, DateTime(2030, 5, 10));
    });

    test('keeps every task when loading multiple entries', () async {
      final first = buildTask(id: 'a');
      final second = buildTask(id: 'b', title: 'Second task');

      await repository.addTask(first);
      await repository.addTask(second);

      final tasks = await repository.getTasks();
      expect(tasks.map((task) => task.id), containsAll(['a', 'b']));
    });

    test('updates an existing task', () async {
      final original = buildTask(id: 'a', title: 'Original title');
      await repository.addTask(original);

      final updated = original.copyWith(
        title: 'Updated title',
        isCompleted: true,
        priority: Priority.low,
      );
      await repository.updateTask(updated);

      final tasks = await repository.getTasks();
      expect(tasks.single.title, 'Updated title');
      expect(tasks.single.isCompleted, isTrue);
      expect(tasks.single.priority, Priority.low);
    });

    test('deletes a task', () async {
      final first = buildTask(id: 'a');
      final second = buildTask(id: 'b', title: 'Second task');
      await repository.addTask(first);
      await repository.addTask(second);

      await repository.deleteTask('a');

      final tasks = await repository.getTasks();
      expect(tasks.single.id, 'b');
    });

    test('persists tasks across box reopen', () async {
      await repository.addTask(buildTask(id: 'persisted'));

      await box.close();
      box = await Hive.openBox<dynamic>(boxName);

      final reopenedRepository = TaskRepositoryImpl(
        HiveTaskLocalDataSource(box),
      );
      final tasks = await reopenedRepository.getTasks();
      expect(tasks.single.id, 'persisted');
    });
  });

  group('TaskRepositoryImpl storage errors', () {
    late MockTaskLocalDataSource dataSource;
    late TaskRepository failingRepository;

    setUp(() {
      dataSource = MockTaskLocalDataSource();
      failingRepository = TaskRepositoryImpl(dataSource);
    });

    test('wraps load errors in TaskStorageException', () async {
      when(() => dataSource.getTasks()).thenThrow(Exception('disk failure'));

      await expectLater(
        failingRepository.getTasks(),
        throwsA(isA<TaskStorageException>()),
      );
    });

    test('wraps add errors in TaskStorageException', () async {
      when(
        () => dataSource.saveTask(any()),
      ).thenThrow(const TaskStorageException('Could not save the task.'));

      await expectLater(
        failingRepository.addTask(buildTask()),
        throwsA(isA<TaskStorageException>()),
      );
    });

    test('wraps update errors in TaskStorageException', () async {
      when(
        () => dataSource.saveTask(any()),
      ).thenThrow(Exception('disk failure'));

      await expectLater(
        failingRepository.updateTask(buildTask()),
        throwsA(isA<TaskStorageException>()),
      );
    });

    test('wraps delete errors in TaskStorageException', () async {
      when(
        () => dataSource.deleteTask(any()),
      ).thenThrow(Exception('disk failure'));

      await expectLater(
        failingRepository.deleteTask('a'),
        throwsA(isA<TaskStorageException>()),
      );
    });

    test('isolates corrupt Hive entries while keeping valid tasks', () async {
      var corruptCount = 0;
      final localDataSource = HiveTaskLocalDataSource(
        box,
        onCorruptRecord: (_) => corruptCount++,
      );
      final resilientRepository = TaskRepositoryImpl(localDataSource);

      await resilientRepository.addTask(buildTask(id: 'valid-1'));
      await box.put('corrupt-entry', {'id': 'bad', 'dueDate': 'invalid-date'});
      await box.put('non-map-entry', 'unexpected-string');

      final tasks = await resilientRepository.getTasks();
      expect(tasks.map((task) => task.id), ['valid-1']);
      expect(corruptCount, 1);
    });

    test(
      'throws TaskStorageException when accessing a closed Hive box',
      () async {
        final closedDataSource = HiveTaskLocalDataSource(box);
        await box.close();

        await expectLater(
          closedDataSource.getTasks(),
          throwsA(isA<TaskStorageException>()),
        );
        await expectLater(
          closedDataSource.saveTask(TaskModel.fromEntity(buildTask())),
          throwsA(isA<TaskStorageException>()),
        );
        await expectLater(
          closedDataSource.deleteTask('a'),
          throwsA(isA<TaskStorageException>()),
        );

        box = await Hive.openBox<dynamic>(boxName);
      },
    );
  });
}
