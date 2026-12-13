import 'package:hive_ce/hive.dart';

import '../errors/app_exception.dart';

/// Opens an AES-256 encrypted Hive box and migrates any legacy plaintext box.
Future<Box<dynamic>> openEncryptedHiveBox({
  required String boxName,
  required List<int> encryptionKey,
  String? legacyBoxName,
}) async {
  try {
    final cipher = HiveAesCipher(encryptionKey);
    final encryptedBox = await Hive.openBox<dynamic>(
      boxName,
      encryptionCipher: cipher,
    );

    if (legacyBoxName != null && await Hive.boxExists(legacyBoxName)) {
      await _migrateLegacyBox(
        legacyBoxName: legacyBoxName,
        targetBox: encryptedBox,
      );
    }

    return encryptedBox;
  } on TaskStorageException {
    rethrow;
  } catch (error) {
    throw TaskStorageException(
      'Could not open encrypted local storage.',
      cause: error,
    );
  }
}

Future<void> _migrateLegacyBox({
  required String legacyBoxName,
  required Box<dynamic> targetBox,
}) async {
  final legacyBox = await Hive.openBox<dynamic>(legacyBoxName);
  try {
    final entriesToCopy = <dynamic, dynamic>{};
    for (final key in legacyBox.keys) {
      if (!targetBox.containsKey(key)) {
        entriesToCopy[key] = legacyBox.get(key);
      }
    }

    if (entriesToCopy.isNotEmpty) {
      await targetBox.putAll(entriesToCopy);
      await targetBox.flush();
    }

    await legacyBox.deleteFromDisk();
  } finally {
    if (legacyBox.isOpen) {
      await legacyBox.close();
    }
  }
}
