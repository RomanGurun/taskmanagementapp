import 'package:get_it/get_it.dart';
import 'package:hive_ce_flutter/hive_flutter.dart';

import '../../features/tasks/data/datasources/hive_task_local_data_source.dart';
import '../../features/tasks/data/datasources/task_local_data_source.dart';
import '../../features/tasks/data/repositories/task_repository_impl.dart';
import '../../features/tasks/domain/repositories/task_repository.dart';
import '../../features/tasks/presentation/cubit/task_cubit.dart';
import '../theme/theme_cubit.dart';

/// Global service locator used by the composition root.
final GetIt getIt = GetIt.instance;

Future<void> configureDependencies() async {
  await Hive.initFlutter();

  final tasksBox = await Hive.openBox<dynamic>(
    HiveTaskLocalDataSource.boxName,
  );
  final settingsBox = await Hive.openBox<dynamic>('settings_box');

  getIt
    ..registerLazySingleton<TaskLocalDataSource>(
      () => HiveTaskLocalDataSource(tasksBox),
    )
    ..registerLazySingleton<TaskRepository>(
      () => TaskRepositoryImpl(getIt<TaskLocalDataSource>()),
    )
    ..registerFactory<TaskCubit>(
      () => TaskCubit(getIt<TaskRepository>()),
    )
    ..registerLazySingleton<ThemeCubit>(
      () => ThemeCubit(settingsBox),
    );
}
