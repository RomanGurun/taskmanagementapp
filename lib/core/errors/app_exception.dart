/// Base exception for errors that are safe to show to the user.
class AppException implements Exception {
  const AppException(this.message, {this.cause});

  final String message;
  final Object? cause;

  @override
  String toString() => 'AppException: $message';
}

/// Thrown when reading from or writing to local storage fails.
class TaskStorageException extends AppException {
  const TaskStorageException(super.message, {super.cause});

  @override
  String toString() => 'TaskStorageException: $message';
}

/// Thrown when task input violates domain constraints.
class TaskValidationException extends AppException {
  const TaskValidationException(super.message, {super.cause});

  @override
  String toString() => 'TaskValidationException: $message';
}
