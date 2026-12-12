import 'package:get_it/get_it.dart';
import 'package:hive_ce_flutter/hive_flutter.dart';

import '../../features/tasks/data/datasources/hive_task_local_data_source.dart';
import '../../features/tasks/data/datasources/task_local_data_source.dart';
import '../../features/tasks/data/repositories/task_repository_impl.dart';
import '../../features/tasks/domain/repositories/task_repository.dart';
import '../../features/tasks/presentation/cubit/task_cubit.dart';
import '../security/encryption_key_provider.dart';
import '../security/hive_box_opener.dart';
import '../theme/theme_cubit.dart';

/// Global service locator used by the composition root.
final GetIt getIt = GetIt.instance;

const String _encryptedSettingsBoxName = 'settings_box_v2';
const String _legacySettingsBoxName = 'settings_box';

bool _hiveInitialized = false;

Future<void> configureDependencies({
  EncryptionKeyProvider? keyProvider,
  String? storagePath,
}) async {
  await getIt.reset();

  if (storagePath != null) {
    Hive.init(storagePath);
    _hiveInitialized = true;
  } else if (!_hiveInitialized) {
    await Hive.initFlutter();
    _hiveInitialized = true;
  }

  final effectiveKeyProvider = keyProvider ?? SecureEncryptionKeyProvider();
  final encryptionKey = await effectiveKeyProvider.getOrCreateKey();

  final tasksBox = await openEncryptedHiveBox(
    boxName: HiveTaskLocalDataSource.boxName,
    legacyBoxName: HiveTaskLocalDataSource.legacyBoxName,
    encryptionKey: encryptionKey,
  );
  final settingsBox = await openEncryptedHiveBox(
    boxName: _encryptedSettingsBoxName,
    legacyBoxName: _legacySettingsBoxName,
    encryptionKey: encryptionKey,
  );

  getIt
    ..registerLazySingleton<TaskLocalDataSource>(
      () => HiveTaskLocalDataSource(tasksBox),
    )
    ..registerLazySingleton<TaskRepository>(
      () => TaskRepositoryImpl(getIt<TaskLocalDataSource>()),
    )
    ..registerFactory<TaskCubit>(() => TaskCubit(getIt<TaskRepository>()))
    ..registerLazySingleton<ThemeCubit>(() => ThemeCubit(settingsBox));
}
