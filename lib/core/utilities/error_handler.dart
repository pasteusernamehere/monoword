import 'package:material_ui/material_ui.dart';

/// Base class for all application errors.
sealed class AppError implements Exception {
  const AppError(this.message, this.userMessage, [this.cause]);

  /// Technical error message for debugging/logging
  final String message;
  
  /// User-friendly error message
  final String userMessage;
  
  /// Optional underlying cause
  final Object? cause;

  @override
  String toString() => 'AppError: $message${cause != null ? ' (Cause: $cause)' : ''}';
}

/// Errors that can occur during EPUB import.
class ImportError extends AppError {
  const ImportError(super.message, super.userMessage, [super.cause]);

  /// Invalid or corrupted EPUB file
  factory ImportError.invalidFile([Object? cause]) => ImportError(
        'Invalid EPUB file',
        'This file doesn\'t appear to be a valid EPUB. Please try a different file.',
        cause,
      );

  /// File is too large to import
  factory ImportError.fileTooLarge(int sizeInMb) => ImportError(
        'File too large: ${sizeInMb}MB',
        'This file is too large (${sizeInMb}MB). Please try a smaller file.',
      );

  /// Storage is full or unavailable
  factory ImportError.storageError([Object? cause]) => ImportError(
        'Storage error during import',
        'Couldn\'t save the file. Your device may be out of storage space.',
        cause,
      );

  /// File access denied
  factory ImportError.permissionDenied([Object? cause]) => ImportError(
        'Permission denied',
        'Can\'t access the selected file. Please check app permissions.',
        cause,
      );
}

/// Errors that can occur during reading.
class ReadingError extends AppError {
  const ReadingError(super.message, super.userMessage, [super.cause]);

  /// Chapter failed to load
  factory ReadingError.chapterLoadFailed(int chapterIndex, [Object? cause]) => ReadingError(
        'Failed to load chapter $chapterIndex',
        'Couldn\'t load this chapter. Please try again.',
        cause,
      );

  /// Invalid reading position
  factory ReadingError.invalidPosition([Object? cause]) => ReadingError(
        'Invalid reading position',
        'Something went wrong with your reading position. Starting from the beginning.',
        cause,
      );

  /// Book data corrupted
  factory ReadingError.dataCorrupted([Object? cause]) => ReadingError(
        'Book data corrupted',
        'This book appears to be corrupted. Please re-import it.',
        cause,
      );
}

/// Errors that can occur with database operations.
class DatabaseError extends AppError {
  const DatabaseError(super.message, super.userMessage, [super.cause]);

  /// Failed to save data
  factory DatabaseError.saveFailed([Object? cause]) => DatabaseError(
        'Failed to save data',
        'Couldn\'t save your progress. Please try again.',
        cause,
      );

  /// Failed to load data
  factory DatabaseError.loadFailed([Object? cause]) => DatabaseError(
        'Failed to load data',
        'Couldn\'t load your data. Please restart the app.',
        cause,
      );

  /// Constraint violation
  factory DatabaseError.constraintViolation([Object? cause]) => DatabaseError(
        'Database constraint violation',
        'Something went wrong. Please try again.',
        cause,
      );
}

/// Errors related to permissions.
class PermissionError extends AppError {
  const PermissionError(super.message, super.userMessage, [super.cause]);

  /// Storage access denied
  factory PermissionError.storageAccess([Object? cause]) => PermissionError(
        'Storage access denied',
        'This app needs permission to access your files. Please grant permission in settings.',
        cause,
      );
}

/// Centralized error handler for consistent error management.
class ErrorHandler {
  /// Handle an error and show appropriate user feedback.
  /// 
  /// [context] - BuildContext for showing snackbars/dialogs
  /// [error] - The error that occurred
  /// [onRetry] - Optional callback for retry actions
  static void handle(
    BuildContext context,
    AppError error, {
    VoidCallback? onRetry,
  }) {
    // Log the technical error (in a real app, this would go to a logging service)
    debugPrint('Application Error: $error');

    // Show user-friendly message
    final snackBar = SnackBar(
      content: Text(error.userMessage),
      backgroundColor: Colors.red.shade700,
      duration: const Duration(seconds: 4),
      action: onRetry != null
          ? SnackBarAction(
              label: 'Retry',
              onPressed: onRetry,
            )
          : null,
    );

    ScaffoldMessenger.of(context).showSnackBar(snackBar);
  }

  /// Handle an error and show a dialog for critical errors.
  static void handleCritical(
    BuildContext context,
    AppError error, {
    VoidCallback? onRetry,
    VoidCallback? onCancel,
  }) {
    debugPrint('Critical Application Error: $error');

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Something went wrong'),
        content: Text(error.userMessage),
        actions: [
          if (onCancel != null)
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                onCancel();
              },
              child: const Text('Cancel'),
            ),
          if (onRetry != null)
            ElevatedButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                onRetry();
              },
              child: const Text('Retry'),
            ),
        ],
      ),
    );
  }

  /// Wrap an async operation with error handling.
  /// 
  /// Returns the result of [operation] if successful, or null if an error occurred.
  static Future<T?> wrapAsync<T>(
    BuildContext context,
    Future<T> Function() operation, {
    AppError Function(Object error)? onError,
    VoidCallback? onRetry,
  }) async {
    try {
      return await operation();
    } catch (e) {
      final appError = onError?.call(e) ?? convertToAppError(e);
      handle(context, appError, onRetry: onRetry);
      return null;
    }
  }

  /// Convert a generic error to an AppError.
  static AppError convertToAppError(Object error) {
    if (error is AppError) return error;
    
    // Convert common exceptions to app errors
    final errorString = error.toString().toLowerCase();
    
    if (errorString.contains('permission') || errorString.contains('access')) {
      return PermissionError.storageAccess(error);
    }
    
    if (errorString.contains('database') || errorString.contains('sqlite')) {
      return DatabaseError.saveFailed(error);
    }
    
    if (errorString.contains('format') || errorString.contains('invalid')) {
      return ImportError.invalidFile(error);
    }
    
    // Generic error
    return const ImportError(
      'Unknown error',
      'Something went wrong. Please try again.',
    );
  }
}
