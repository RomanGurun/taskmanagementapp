import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:hive_ce/hive.dart';

import '../errors/app_exception.dart';

/// Provides a 256-bit AES key for encrypting local Hive boxes.
abstract interface class EncryptionKeyProvider {
  Future<List<int>> getOrCreateKey();
}

/// Persists the Hive encryption key in Android Keystore / Apple Keychain.
class SecureEncryptionKeyProvider implements EncryptionKeyProvider {
  SecureEncryptionKeyProvider([
    FlutterSecureStorage? secureStorage,
    List<int> Function()? keyGenerator,
  ]) : _secureStorage =
           secureStorage ??
           const FlutterSecureStorage(
             aOptions: AndroidOptions(resetOnError: false),
             iOptions: IOSOptions(
               accessibility: KeychainAccessibility.first_unlock_this_device,
             ),
           ),
       _keyGenerator = keyGenerator ?? Hive.generateSecureKey;

  static const String storageKey = 'hive_encryption_key_v1';
  static const int _aes256KeyLength = 32;

  final FlutterSecureStorage _secureStorage;
  final List<int> Function() _keyGenerator;

  @override
  Future<List<int>> getOrCreateKey() async {
    try {
      final encoded = await _secureStorage.read(key: storageKey);
      if (encoded != null && encoded.isNotEmpty) {
        final decoded = _tryDecodeKey(encoded);
        if (decoded != null) {
          return decoded;
        }
      }

      final newKey = _keyGenerator();
      if (newKey.length != _aes256KeyLength) {
        throw const TaskStorageException(
          'Generated encryption key has an invalid length.',
        );
      }

      await _secureStorage.write(
        key: storageKey,
        value: base64UrlEncode(newKey),
      );
      return List<int>.unmodifiable(newKey);
    } on TaskStorageException {
      rethrow;
    } catch (error) {
      throw TaskStorageException(
        'Could not access secure device key storage.',
        cause: error,
      );
    }
  }

  List<int>? _tryDecodeKey(String encoded) {
    try {
      final bytes = base64Url.decode(encoded);
      if (bytes.length != _aes256KeyLength) return null;
      return List<int>.unmodifiable(bytes);
    } on FormatException {
      return null;
    }
  }
}
