import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:mocktail/mocktail.dart';
import 'package:taskmanagement/core/theme/theme_cubit.dart';

class MockBox extends Mock implements Box<dynamic> {}

void main() {
  late Directory tempDir;

  setUpAll(() async {
    tempDir = await Directory.systemTemp.createTemp('theme_cubit_test_');
    Hive.init(tempDir.path);
  });

  tearDown(() async {
    await Hive.close();
  });

  tearDownAll(() async {
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  group('ThemeCubit', () {
    test('defaults to light mode when no preference is stored', () async {
      final cubit = ThemeCubit();
      expect(cubit.state, ThemeMode.light);
      expect(cubit.isDarkMode, isFalse);
      await cubit.close();
    });

    test(
      'loads dark mode from Hive settings box and persists toggles',
      () async {
        final box = await Hive.openBox<dynamic>('theme_test_box');
        await box.put('dark_mode', true);

        final cubit = ThemeCubit(box);
        expect(cubit.state, ThemeMode.dark);
        expect(cubit.isDarkMode, isTrue);

        await cubit.toggleTheme();
        expect(cubit.state, ThemeMode.light);
        expect(box.get('dark_mode'), isFalse);

        await cubit.close();
        await box.deleteFromDisk();
      },
    );

    test('still switches theme if persisting to storage fails', () async {
      final mockBox = MockBox();
      when(() => mockBox.get('dark_mode')).thenReturn(false);
      when(
        () => mockBox.put('dark_mode', true),
      ).thenThrow(Exception('write failure'));

      final cubit = ThemeCubit(mockBox);
      await cubit.toggleTheme();

      expect(cubit.state, ThemeMode.dark);
      await cubit.close();
    });
  });
}
