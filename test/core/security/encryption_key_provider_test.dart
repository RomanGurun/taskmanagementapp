import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:taskmanagement/core/errors/app_exception.dart';
import 'package:taskmanagement/core/security/encryption_key_provider.dart';

class MockFlutterSecureStorage extends Mock implements FlutterSecureStorage {}

void main() {
  late MockFlutterSecureStorage storage;

  setUp(() {
    storage = MockFlutterSecureStorage();
  });

  group('SecureEncryptionKeyProvider', () {
    test('generates and persists a 32-byte key when none is stored', () async {
      final generated = List<int>.generate(32, (index) => index + 1);
      final expectedEncoded = base64UrlEncode(generated);

      when(
        () => storage.read(key: SecureEncryptionKeyProvider.storageKey),
      ).thenAnswer((_) async => null);
      when(
        () => storage.write(
          key: SecureEncryptionKeyProvider.storageKey,
          value: expectedEncoded,
        ),
      ).thenAnswer((_) async {});

      final provider = SecureEncryptionKeyProvider(storage, () => generated);

      final key = await provider.getOrCreateKey();

      expect(key, generated);
      verify(
        () => storage.write(
          key: SecureEncryptionKeyProvider.storageKey,
          value: expectedEncoded,
        ),
      ).called(1);
    });

    test('returns existing valid 32-byte key without overwriting', () async {
      final existing = List<int>.filled(32, 7);
      when(
        () => storage.read(key: SecureEncryptionKeyProvider.storageKey),
      ).thenAnswer((_) async => base64UrlEncode(existing));

      final provider = SecureEncryptionKeyProvider(storage);

      final key = await provider.getOrCreateKey();

      expect(key, existing);
      verifyNever(
        () => storage.write(
          key: any(named: 'key'),
          value: any(named: 'value'),
        ),
      );
    });

    test(
      'regenerates key when stored key is malformed or wrong length',
      () async {
        final freshKey = List<int>.filled(32, 9);
        when(
          () => storage.read(key: SecureEncryptionKeyProvider.storageKey),
        ).thenAnswer((_) async => base64UrlEncode([1, 2, 3]));
        when(
          () => storage.write(
            key: SecureEncryptionKeyProvider.storageKey,
            value: base64UrlEncode(freshKey),
          ),
        ).thenAnswer((_) async {});

        final provider = SecureEncryptionKeyProvider(storage, () => freshKey);

        final key = await provider.getOrCreateKey();

        expect(key, freshKey);
        verify(
          () => storage.write(
            key: SecureEncryptionKeyProvider.storageKey,
            value: base64UrlEncode(freshKey),
          ),
        ).called(1);
      },
    );

    test('wraps secure storage failures in TaskStorageException', () async {
      when(
        () => storage.read(key: SecureEncryptionKeyProvider.storageKey),
      ).thenThrow(Exception('keystore locked'));

      final provider = SecureEncryptionKeyProvider(storage);

      await expectLater(
        provider.getOrCreateKey(),
        throwsA(isA<TaskStorageException>()),
      );
    });
  });
}
