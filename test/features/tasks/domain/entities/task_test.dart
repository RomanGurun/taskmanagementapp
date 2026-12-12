import 'package:flutter_test/flutter_test.dart';
import 'package:taskmanagement/features/tasks/domain/entities/task.dart';

import '../../../../helpers/test_tasks.dart';

void main() {
  group('Task', () {
    test(
      'isOverdueAt compares by calendar day and ignores completed tasks',
      () {
        final reference = DateTime(2026, 12, 12, 23, 59);

        final overdueTask = buildTask(dueDate: DateTime(2026, 12, 11, 9));
        final dueTodayTask = buildTask(dueDate: DateTime(2026, 12, 12, 0));
        final futureTask = buildTask(dueDate: DateTime(2026, 12, 13, 0));
        final completedPastTask = buildTask(
          dueDate: DateTime(2026, 12, 10, 0),
          isCompleted: true,
        );

        expect(overdueTask.isOverdueAt(reference), isTrue);
        expect(dueTodayTask.isOverdueAt(reference), isFalse);
        expect(futureTask.isOverdueAt(reference), isFalse);
        expect(completedPastTask.isOverdueAt(reference), isFalse);
      },
    );

    test('exposes pending, statusLabel and priority ordering weights', () {
      final pending = buildTask();
      final completed = buildTask(isCompleted: true);

      expect(pending.isPending, isTrue);
      expect(pending.statusLabel, 'Pending');
      expect(completed.isPending, isFalse);
      expect(completed.statusLabel, 'Completed');

      expect(Priority.low.weight, lessThan(Priority.medium.weight));
      expect(Priority.medium.weight, lessThan(Priority.high.weight));
    });
  });
}
