import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskmanagement/core/theme/app_theme.dart';
import 'package:taskmanagement/core/theme/theme_cubit.dart';
import 'package:taskmanagement/features/tasks/domain/entities/task.dart';
import 'package:taskmanagement/features/tasks/presentation/cubit/task_cubit.dart';
import 'package:taskmanagement/features/tasks/presentation/screens/task_list_screen.dart';

import '../../../../helpers/fake_task_repository.dart';
import '../../../../helpers/test_tasks.dart';

void _setTestSurface(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Future<TaskCubit> _pumpApp(
  WidgetTester tester,
  FakeTaskRepository repository,
) async {
  _setTestSurface(tester);

  final cubit = TaskCubit(repository);
  final themeCubit = ThemeCubit();
  addTearDown(cubit.close);
  addTearDown(themeCubit.close);

  await cubit.loadTasks();

  await tester.pumpWidget(
    MultiBlocProvider(
      providers: [
        BlocProvider<TaskCubit>.value(value: cubit),
        BlocProvider<ThemeCubit>.value(value: themeCubit),
      ],
      child: MaterialApp(theme: AppTheme.light, home: const TaskListScreen()),
    ),
  );
  await tester.pumpAndSettle();

  return cubit;
}

void main() {
  group('Task detail screen', () {
    testWidgets('displays full task details and toggles status', (
      tester,
    ) async {
      final repository = FakeTaskRepository([
        buildTask(
          id: 'a',
          title: 'Security review',
          description: 'Full description visible without ellipsis truncation.',
          priority: Priority.high,
          dueDate: DateTime.now().subtract(const Duration(days: 1)),
        ),
      ]);

      await _pumpApp(tester, repository);

      await tester.tap(find.byKey(const ValueKey('task_card_a')));
      await tester.pumpAndSettle();

      expect(find.text('Task details'), findsOneWidget);
      expect(find.text('Security review'), findsOneWidget);
      expect(
        find.text('Full description visible without ellipsis truncation.'),
        findsOneWidget,
      );
      expect(find.text('Overdue'), findsOneWidget);

      await tester.tap(find.byKey(const Key('detail_toggle_status_button')));
      await tester.pumpAndSettle();

      expect(repository.tasks.single.isCompleted, isTrue);
      expect(find.text('Mark as pending'), findsOneWidget);
    });

    testWidgets('updates detail screen after editing and pops after deleting', (
      tester,
    ) async {
      final repository = FakeTaskRepository([
        buildTask(id: 'a', title: 'Before edit'),
      ]);

      await _pumpApp(tester, repository);

      await tester.tap(find.byKey(const ValueKey('task_card_a')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('detail_edit_button')));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('task_title_field')),
        'After edit',
      );
      final saveButton = find.byKey(const Key('save_task_button'));
      await tester.ensureVisible(saveButton);
      await tester.tap(saveButton);
      await tester.pumpAndSettle();

      expect(find.text('Task details'), findsOneWidget);
      expect(find.text('After edit'), findsOneWidget);

      await tester.tap(find.byKey(const Key('detail_delete_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('empty_tasks_state')), findsOneWidget);
      expect(repository.tasks, isEmpty);
    });
  });
}
