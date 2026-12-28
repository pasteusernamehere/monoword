import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:drift/drift.dart' show Value;

import 'package:monoword/core/storage/database.dart';
import 'package:monoword/core/storage/database_provider.dart';
import 'package:monoword/app/router.dart';
import 'package:monoword/core/platform/providers.dart';
import '../test/mocks/in_memory_document_storage.dart';

/// Real widget-rendering integration tests for the Reader screen.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;
  late GoRouter router;
  late InMemoryDocumentStorage storage;

  setUp(() async {
    db = AppDatabase.forTesting();
    router = createRouter();
    storage = InMemoryDocumentStorage();
    
    // Load the real test EPUB file
    final epubFile = File('test/fixtures/epubs/original_test_book.epub');
    final epubBytes = await epubFile.readAsBytes();
    await storage.saveDocument(epubBytes, 'test_book.epub');
    
    await db.into(db.books).insert(BooksCompanion.insert(
      title: 'Test Book',
      author: Value('Test Author'),
      storageKey: 'test_book.epub',
    ));
  });

  tearDown(() async {
    await db.closeDatabase();
  });

  Widget wrapWithProviders(Widget child) {
    return ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(db),
        documentStorageProvider.overrideWithValue(storage),
      ],
      child: MaterialApp.router(
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: const [Locale('en', 'US')],
        routerConfig: router,
      ),
    );
  }

  group('RsvpReaderScreen - Real Widget Tests', () {
    testWidgets('reader screen loads and displays book content', 
        (WidgetTester tester) async {
      await tester.pumpWidget(wrapWithProviders(const SizedBox.shrink()));
      
      // Navigate to reader screen.
      router.go('/reader/1');
      await tester.pumpAndSettle();

      // Wait for book to load.
      await tester.pumpAndSettle(const Duration(seconds: 3));

      // Verify we're on the reader screen (back button should be visible).
      expect(find.byIcon(Icons.arrow_back), findsOneWidget);
      
      // Verify playback controls are present.
      expect(find.byIcon(Icons.play_arrow), findsWidgets);
      expect(find.byIcon(Icons.settings), findsOneWidget);
    });

    testWidgets('play button changes to pause when tapped', 
        (WidgetTester tester) async {
      await tester.pumpWidget(wrapWithProviders(const SizedBox.shrink()));
      
      // Navigate to reader screen.
      router.go('/reader/1');
      await tester.pumpAndSettle();

      // Wait for book to load.
      await tester.pumpAndSettle(const Duration(seconds: 3));

      // Find and tap the play button.
      final playButton = find.byIcon(Icons.play_arrow).first;
      expect(playButton, findsOneWidget);
      
      await tester.tap(playButton);
      await tester.pumpAndSettle();

      // Verify play button changed to pause.
      expect(find.byIcon(Icons.pause), findsWidgets);
    });

    testWidgets('reader accepts bookmark position parameters', 
        (WidgetTester tester) async {
      await tester.pumpWidget(wrapWithProviders(const SizedBox.shrink()));
      
      // Navigate to reader with bookmark position.
      router.go('/reader/1?chapter=2&word=50');
      await tester.pumpAndSettle();

      // Wait for book to load.
      await tester.pumpAndSettle(const Duration(seconds: 3));

      // Verify we're on reader screen (back button should be visible).
      expect(find.byIcon(Icons.arrow_back), findsOneWidget);
    });
  });

  group('Reader Screen Integration', () {
    testWidgets('can navigate to bookmarks screen', 
        (WidgetTester tester) async {
      await tester.pumpWidget(wrapWithProviders(const SizedBox.shrink()));
      
      // Navigate to bookmarks screen.
      router.go('/bookmarks/1');
      await tester.pumpAndSettle();

      // Wait for bookmarks to load.
      await tester.pump(const Duration(milliseconds: 200));

      // Verify we're on the bookmarks screen (should see "Bookmarks" title).
      expect(find.text('Bookmarks'), findsOneWidget);
    });
  });
}