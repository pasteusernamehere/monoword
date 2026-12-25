import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:rsvp_reader/core/utilities/error_handler.dart';

void main() {
  group('AppError Types', () {
    test('ImportError.invalidFile has correct messages', () {
      final error = ImportError.invalidFile();
      
      expect(error.message, equals('Invalid EPUB file'));
      expect(error.userMessage, contains('valid EPUB'));
    });

    test('ImportError.fileTooLarge includes size in message', () {
      final error = ImportError.fileTooLarge(100);
      
      expect(error.message, contains('100MB'));
      expect(error.userMessage, contains('100MB'));
    });

    test('ReadingError.chapterLoadFailed includes chapter index', () {
      final error = ReadingError.chapterLoadFailed(5);
      
      expect(error.message, contains('chapter 5'));
      expect(error.userMessage, isNotEmpty);
    });

    test('DatabaseError.saveFailed has correct messages', () {
      final error = DatabaseError.saveFailed();
      
      expect(error.message, equals('Failed to save data'));
      expect(error.userMessage, contains('save'));
    });

    test('PermissionError.storageAccess has correct messages', () {
      final error = PermissionError.storageAccess();
      
      expect(error.message, equals('Storage access denied'));
      expect(error.userMessage, contains('permission'));
    });

    test('AppError toString includes cause when provided', () {
      final cause = Exception('Test exception');
      final error = ImportError.invalidFile(cause);
      
      expect(error.toString(), contains('Test exception'));
    });
  });

  group('ErrorHandler', () {
    testWidgets('shows snackbar with user-friendly message', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () {
                  ErrorHandler.handle(
                    context,
                    ImportError.invalidFile(),
                  );
                },
                child: const Text('Show Error'),
              ),
            ),
          ),
        ),
      );

      // Tap the button to show error
      await tester.tap(find.text('Show Error'));
      await tester.pump();

      // Verify snackbar is shown with user-friendly message
      expect(
        find.textContaining('valid EPUB'),
        findsOneWidget,
      );
    });

    testWidgets('shows retry action when callback provided', (tester) async {
      bool retryCalled = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () {
                  ErrorHandler.handle(
                    context,
                    DatabaseError.saveFailed(),
                    onRetry: () => retryCalled = true,
                  );
                },
                child: const Text('Show Error'),
              ),
            ),
          ),
        ),
      );

      // Tap the button to show error
      await tester.tap(find.text('Show Error'));
      await tester.pump();

      // Verify retry action is present (don't tap it, just verify it exists)
      expect(find.text('Retry'), findsOneWidget);
    });

    testWidgets('wrapAsync returns result on success', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () async {
                  final result = await ErrorHandler.wrapAsync(
                    context,
                    () async => 'Success',
                  );
                  expect(result, equals('Success'));
                },
                child: const Text('Test'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Test'));
      await tester.pump();
    });

    testWidgets('wrapAsync shows error on failure', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () async {
                  final result = await ErrorHandler.wrapAsync<String>(
                    context,
                    () async => throw Exception('Test error'),
                  );
                  expect(result, isNull);
                },
                child: const Text('Test'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Test'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      // Should show error snackbar
      expect(find.byType(SnackBar), findsOneWidget);
    });

    test('converts permission exceptions correctly', () {
      final error = ErrorHandler.convertToAppError(
        Exception('Permission denied'),
      );
      
      expect(error, isA<PermissionError>());
    });

    test('converts database exceptions correctly', () {
      final error = ErrorHandler.convertToAppError(
        Exception('Database error occurred'),
      );
      
      expect(error, isA<DatabaseError>());
    });

    test('converts format exceptions to ImportError', () {
      final error = ErrorHandler.convertToAppError(
        Exception('Invalid format'),
      );
      
      expect(error, isA<ImportError>());
    });

    test('converts unknown exceptions to generic ImportError', () {
      final error = ErrorHandler.convertToAppError(
        Exception('Something weird happened'),
      );
      
      expect(error, isA<ImportError>());
      expect(error.userMessage, contains('Something went wrong'));
    });
  });

  group('Error Handling Integration', () {
    test('all error types have user-friendly messages', () {
      final errors = [
        ImportError.invalidFile(),
        ImportError.fileTooLarge(50),
        ImportError.storageError(),
        ImportError.permissionDenied(),
        ReadingError.chapterLoadFailed(1),
        DatabaseError.saveFailed(),
        DatabaseError.loadFailed(),
        PermissionError.storageAccess(),
      ];

      for (final error in errors) {
        expect(error.userMessage, isNotEmpty);
        expect(error.userMessage.length, greaterThan(10));
        // User messages should not contain technical jargon
        expect(error.userMessage.toLowerCase(), isNot(contains('exception')));
        expect(error.userMessage.toLowerCase(), isNot(contains('null')));
      }
    });
  });
}
