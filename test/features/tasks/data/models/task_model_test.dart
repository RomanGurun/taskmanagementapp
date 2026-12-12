import 'package:flutter_test/flutter_test.dart';
import 'package:taskmanagement/features/tasks/data/models/task_model.dart';
import 'package:taskmanagement/features/tasks/domain/entities/task.dart';

import '../../../../helpers/test_tasks.dart';

void main() {
  group('TaskModel', () {
    test('roundtrips through map serialization with schemaVersion', () {
      final task = buildTask(
        id: 'task-42',
        title: 'Audit storage',
        description: 'Verify encryption and schema.',
        priority: Priority.high,
        isCompleted: true,
      );

      final map = TaskModel.fromEntity(task).toMap();
      expect(map['schemaVersion'], TaskModel.currentSchemaVersion);

      final restored = TaskModel.fromMap(map).toEntity();
      expect(restored, task);
    });

    test('falls back to medium priority for unknown priority values', () {
      final model = TaskModel.fromMap({
        'id': '1',
        'title': 'Task',
        'priority': 'critical',
        'dueDate': '2030-01-01T00:00:00.000',
      });

      expect(model.priority, Priority.medium);
      expect(model.createdAt, DateTime(2030));
    });

    test('throws FormatException for malformed or invalid fields', () {
      expect(
        () => TaskModel.fromMap({
          'id': '',
          'title': 'Valid',
          'dueDate': '2030-01-01T00:00:00.000',
        }),
        throwsFormatException,
      );
      expect(
        () => TaskModel.fromMap({
          'id': '1',
          'title': '   ',
          'dueDate': '2030-01-01T00:00:00.000',
        }),
        throwsFormatException,
      );
      expect(
        () => TaskModel.fromMap({
          'id': '1',
          'title': 'Valid',
          'dueDate': 'not-a-date',
        }),
        throwsFormatException,
      );
      expect(
        () => TaskModel.fromMap({
          'id': '1',
          'title': 'Valid',
          'dueDate': '2030-01-01T00:00:00.000',
          'description': 123,
        }),
        throwsFormatException,
      );
      expect(
        () => TaskModel.fromMap({
          'id': '1',
          'title': 'Valid',
          'dueDate': '2030-01-01T00:00:00.000',
          'isCompleted': 'yes',
        }),
        throwsFormatException,
      );
    });
  });
}
