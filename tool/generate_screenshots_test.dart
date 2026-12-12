import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskmanagement/core/theme/app_theme.dart';
import 'package:taskmanagement/core/theme/theme_cubit.dart';
import 'package:taskmanagement/features/tasks/domain/entities/task.dart';
import 'package:taskmanagement/features/tasks/presentation/cubit/task_cubit.dart';
import 'package:taskmanagement/features/tasks/presentation/screens/task_form_screen.dart';
import 'package:taskmanagement/features/tasks/presentation/screens/task_list_screen.dart';

import '../test/helpers/fake_task_repository.dart';
import '../test/helpers/test_tasks.dart';

/// Generates README screenshots with the real Flutter renderer.
///
/// Run with:
/// ```
/// flutter test tool/generate_screenshots_test.dart
/// ```
const Key _boundaryKey = Key('screenshot-boundary');

String _flutterRoot() {
  final fromEnvironment = Platform.environment['FLUTTER_ROOT'];
  if (fromEnvironment != null && fromEnvironment.isNotEmpty) {
    return fromEnvironment;
  }

  var directory = File(Platform.resolvedExecutable).parent;
  for (var i = 0; i < 5; i++) {
    directory = directory.parent;
  }
  return directory.path;
}

Future<ByteData> _readFont(String path) async {
  final bytes = await File(path).readAsBytes();
  return ByteData.view(bytes.buffer);
}

Future<void> _loadFonts() async {
  final materialFonts = '${_flutterRoot()}/bin/cache/artifacts/material_fonts';

  // Material text styles request "Roboto"; the test renderer defaults to
  // "Ahem". Load the real font under both names so screenshots show text.
  for (final family in ['Roboto', 'Ahem']) {
    final textFonts = FontLoader(family)
      ..addFont(_readFont('$materialFonts/Roboto-Regular.ttf'))
      ..addFont(_readFont('$materialFonts/Roboto-Medium.ttf'))
      ..addFont(_readFont('$materialFonts/Roboto-Bold.ttf'));
    await textFonts.load();
  }

  final iconFonts = FontLoader('MaterialIcons')
    ..addFont(_readFont('$materialFonts/MaterialIcons-Regular.otf'));
  await iconFonts.load();
}

void _configureView(WidgetTester tester) {
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Future<ThemeCubit> _pumpScreenshotApp(
  WidgetTester tester, {
  required FakeTaskRepository repository,
  required Widget home,
  bool darkMode = false,
}) async {
  final taskCubit = TaskCubit(repository);
  final themeCubit = ThemeCubit();

  addTearDown(taskCubit.close);
  addTearDown(themeCubit.close);

  await taskCubit.loadTasks();

  if (darkMode) {
    await themeCubit.toggleTheme();
  }

  await tester.pumpWidget(
    RepaintBoundary(
      key: _boundaryKey,
      child: MultiBlocProvider(
        providers: [
          BlocProvider<TaskCubit>.value(value: taskCubit),
          BlocProvider<ThemeCubit>.value(value: themeCubit),
        ],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: darkMode ? ThemeMode.dark : ThemeMode.light,
          home: home,
        ),
      ),
    ),
  );
  debugPrint('PUMP: widget pumped for $home');
  await tester.pump(const Duration(milliseconds: 400));
  debugPrint('PUMP: settled');

  return themeCubit;
}

Future<void> _capture(WidgetTester tester, String name) async {
  debugPrint('CAPTURE: start $name');
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byKey(_boundaryKey),
  );
  debugPrint('CAPTURE: boundary ${boundary.size}');
  final image = await tester.runAsync(
    () => boundary.toImage(pixelRatio: 3),
  );
  debugPrint('CAPTURE: image ${image?.width}x${image?.height}');
  final bytes = await tester.runAsync(
    () => image!.toByteData(format: ui.ImageByteFormat.png),
  );
  debugPrint('CAPTURE: bytes ${bytes?.lengthInBytes}');
  final file = File('screenshots/$name.png');
  file.parent.createSync(recursive: true);
  file.writeAsBytesSync(bytes!.buffer.asUint8List());
  image?.dispose();
  debugPrint('CAPTURE: wrote $file');
}

List<Task> _demoTasks() {
  final now = DateTime.now();
  return [
    buildTask(
      id: '1',
      title: 'Finish Flutter assignment',
      description: 'Polish the architecture, tests and README before submitting.',
      priority: Priority.high,
      dueDate: now.add(const Duration(days: 1)),
      createdAt: now.subtract(const Duration(days: 6)),
    ),
    buildTask(
      id: '2',
      title: 'Review pull request',
      description: 'Check the new task filtering logic.',
      priority: Priority.medium,
      dueDate: now.add(const Duration(days: 3)),
      createdAt: now.subtract(const Duration(days: 5)),
    ),
    buildTask(
      id: '3',
      title: 'Grocery shopping',
      description: 'Milk, eggs, coffee and fresh fruit.',
      priority: Priority.low,
      dueDate: now,
      createdAt: now.subtract(const Duration(days: 4)),
    ),
    buildTask(
      id: '4',
      title: 'Read 20 pages',
      description: 'Continue reading the Flutter architecture guide.',
      priority: Priority.low,
      dueDate: now.subtract(const Duration(days: 2)),
      createdAt: now.subtract(const Duration(days: 3)),
    ),
    buildTask(
      id: '5',
      title: 'Book dentist appointment',
      description: 'Call the clinic before Friday.',
      priority: Priority.medium,
      dueDate: now.add(const Duration(days: 5)),
      isCompleted: true,
      createdAt: now.subtract(const Duration(days: 2)),
    ),
  ];
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(_loadFonts);

  testWidgets('capture task list', (tester) async {
    _configureView(tester);
    await _pumpScreenshotApp(
      tester,
      repository: FakeTaskRepository(_demoTasks()),
      home: const TaskListScreen(),
    );
    await _capture(tester, 'task_list');
  });

  testWidgets('capture empty state', (tester) async {
    _configureView(tester);
    await _pumpScreenshotApp(
      tester,
      repository: FakeTaskRepository(),
      home: const TaskListScreen(),
    );
    await _capture(tester, 'empty_state');
  });

  testWidgets('capture dark mode', (tester) async {
    _configureView(tester);
    await _pumpScreenshotApp(
      tester,
      repository: FakeTaskRepository(_demoTasks()),
      home: const TaskListScreen(),
      darkMode: true,
    );
    await _capture(tester, 'dark_mode');
  });

  testWidgets('capture new task form', (tester) async {
    _configureView(tester);
    await _pumpScreenshotApp(
      tester,
      repository: FakeTaskRepository(),
      home: const TaskFormScreen(),
    );
    await _capture(tester, 'new_task_form');
  });

  testWidgets('capture delete confirmation', (tester) async {
    _configureView(tester);
    await _pumpScreenshotApp(
      tester,
      repository: FakeTaskRepository(_demoTasks().take(2).toList()),
      home: const TaskListScreen(),
    );

    await tester.tap(find.byKey(const ValueKey('task_delete_1')));
    await tester.pumpAndSettle();

    await _capture(tester, 'delete_confirmation');
  });
}
