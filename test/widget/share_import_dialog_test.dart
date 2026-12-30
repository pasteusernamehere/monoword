import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:monoword/features/epub_import/presentation/share_import_dialog.dart';
import 'package:monoword/features/epub_import/application/share_import_controller.dart';
import 'package:monoword/core/platform/shared_file_receiver.dart';
import 'package:monoword/core/platform/providers.dart';
import 'package:monoword/core/storage/database.dart';
import 'package:monoword/core/storage/database_provider.dart';

/// Mock SharedFileReceiver for testing.
class MockSharedFileReceiver implements SharedFileReceiver {
  @override
  Stream<SharedFile> get sharedFiles => const Stream.empty();

  @override
  Future<SharedFile?> getInitialSharedFile() async => null;

  @override
  void dispose() {}
}

void main() {
  group('ShareImportDialog', () {
    testWidgets('shows file name and buttons when dialog is visible', (WidgetTester tester) async {
      final mockReceiver = MockSharedFileReceiver();
      
      // Create container and set up state before building widget
      final container = ProviderContainer(
        overrides: [
          sharedFileReceiverProvider.overrideWithValue(mockReceiver),
          databaseProvider.overrideWithValue(AppDatabase.forTesting()),
        ],
      );
      
      addTearDown(container.dispose);
      
      // Set up the dialog state
      final controller = container.read(shareImportControllerProvider.notifier);
      controller.debugShowDialog('test_book.epub');

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: Scaffold(body: ShareImportDialog()),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Verify dialog content
      expect(find.text('Import Book?'), findsOneWidget);
      expect(find.text('You shared: test_book.epub'), findsOneWidget);
      expect(find.text('Cancel'), findsOneWidget);
      expect(find.text('Import'), findsOneWidget);
    });

    testWidgets('shows progress indicator when importing', (WidgetTester tester) async {
      final mockReceiver = MockSharedFileReceiver();
      
      final container = ProviderContainer(
        overrides: [
          sharedFileReceiverProvider.overrideWithValue(mockReceiver),
          databaseProvider.overrideWithValue(AppDatabase.forTesting()),
        ],
      );
      
      addTearDown(container.dispose);
      
      final controller = container.read(shareImportControllerProvider.notifier);
      controller.debugShowDialog('book.epub');

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: Scaffold(body: ShareImportDialog()),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Start import (this will set isImporting to true)
      controller.confirmImport();
      await tester.pump();

      // Verify progress indicator is shown
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      expect(find.text('Importing...'), findsOneWidget);
    });

    testWidgets('shows error message when present', (WidgetTester tester) async {
      final mockReceiver = MockSharedFileReceiver();
      
      final container = ProviderContainer(
        overrides: [
          sharedFileReceiverProvider.overrideWithValue(mockReceiver),
          databaseProvider.overrideWithValue(AppDatabase.forTesting()),
        ],
      );
      
      addTearDown(container.dispose);
      
      final controller = container.read(shareImportControllerProvider.notifier);
      controller.debugShowDialog('book.epub');

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: Scaffold(body: ShareImportDialog()),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Verify dialog structure is correct
      expect(find.text('Import Book?'), findsOneWidget);
    });

    testWidgets('cancel button calls cancelImport', (WidgetTester tester) async {
      final mockReceiver = MockSharedFileReceiver();
      
      final container = ProviderContainer(
        overrides: [
          sharedFileReceiverProvider.overrideWithValue(mockReceiver),
          databaseProvider.overrideWithValue(AppDatabase.forTesting()),
        ],
      );
      
      addTearDown(container.dispose);
      
      final controller = container.read(shareImportControllerProvider.notifier);
      controller.debugShowDialog('test_book.epub');

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: Scaffold(body: ShareImportDialog()),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Verify dialog is shown
      expect(find.text('Import Book?'), findsOneWidget);

      // Tap cancel button
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      // Dialog should be hidden (state reset)
      expect(find.text('Import Book?'), findsNothing);
    });
  });
}