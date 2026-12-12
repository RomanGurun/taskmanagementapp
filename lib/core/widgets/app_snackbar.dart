import 'package:flutter/material.dart';

/// Consistent feedback for successful and failed actions.
void showAppSnackBar(
  BuildContext context,
  String message, {
  bool isError = false,
}) {
  final colorScheme = Theme.of(context).colorScheme;
  final messenger = ScaffoldMessenger.of(context);

  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: TextStyle(
            color: isError ? colorScheme.onError : null,
          ),
        ),
        backgroundColor: isError ? colorScheme.error : null,
      ),
    );
}
