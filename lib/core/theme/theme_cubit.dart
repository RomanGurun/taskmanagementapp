import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hive_ce/hive.dart';

/// Persists the user's theme preference in the settings box.
///
/// The box is optional so widget tests can create a cubit without Hive.
class ThemeCubit extends Cubit<ThemeMode> {
  ThemeCubit([this._settingsBox])
      : super(
          _settingsBox?.get(_darkModeKey) == true
              ? ThemeMode.dark
              : ThemeMode.light,
        );

  static const String _darkModeKey = 'dark_mode';

  final Box<dynamic>? _settingsBox;

  bool get isDarkMode => state == ThemeMode.dark;

  Future<void> toggleTheme() async {
    final nextMode = isDarkMode ? ThemeMode.light : ThemeMode.dark;

    try {
      await _settingsBox?.put(_darkModeKey, nextMode == ThemeMode.dark);
    } on Object {
      // A theme preference failure must never block the UI.
    }

    emit(nextMode);
  }
}
