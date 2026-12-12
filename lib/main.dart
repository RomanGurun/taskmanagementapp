import 'package:flutter/material.dart';

import 'app.dart';
import 'core/di/injection_container.dart';
import 'core/errors/app_exception.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await _launchApp();
}

Future<void> _launchApp() async {
  try {
    await configureDependencies();
    runApp(const TaskManagementApp());
  } on Object catch (error) {
    final message = error is AppException
        ? error.message
        : 'Could not initialize local storage. Please try again.';
    runApp(StartupErrorApp(message: message, onRetry: _launchApp));
  }
}
