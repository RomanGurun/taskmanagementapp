import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:taskmanagement/core/security/hive_box_opener.dart';

void main() {
  late Directory tempDir;

  setUpAll(() async {
    tempDir = await Directory.systemTemp.createTemp('hive_box_opener_test_');
    Hive.init(tempDir.path);
  });

  tearDown(() async {
    await Hive.close();
  });

  tearDownAll(() async {
    await Hive.close();
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  group('openEncryptedHiveBox', () {
    test(
      'encrypts stored values and refuses reopening without cipher',
      () async {
        final key = Hive.generateSecureKey();
        final box = await openEncryptedHiveBox(
          boxName: 'secure_tasks_test',
          encryptionKey: key,
        );
        await box.put('task-1', {'title': 'Confidential task'});
        await box.close();

        await expectLater(
          Hive.openBox<dynamic>('secure_tasks_test'),
          throwsA(anything),
        );

        final reopened = await openEncryptedHiveBox(
          boxName: 'secure_tasks_test',
          encryptionKey: key,
        );
        expect(reopened.get('task-1'), {'title': 'Confidential task'});
        await reopened.deleteFromDisk();
      },
    );

    test(
      'migrates legacy unencrypted box and removes plaintext file',
      () async {
        const legacyName = 'legacy_tasks_test';
        const encryptedName = 'migrated_tasks_test';
        final key = Hive.generateSecureKey();

        final legacyBox = await Hive.openBox<dynamic>(legacyName);
        await legacyBox.put('task-1', {'title': 'Legacy task'});
        await legacyBox.close();
        expect(await Hive.boxExists(legacyName), isTrue);

        final encryptedBox = await openEncryptedHiveBox(
          boxName: encryptedName,
          legacyBoxName: legacyName,
          encryptionKey: key,
        );

        expect(encryptedBox.get('task-1'), {'title': 'Legacy task'});
        expect(await Hive.boxExists(legacyName), isFalse);

        await encryptedBox.deleteFromDisk();
      },
    );
  });
}
