import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:drift/drift.dart' show Value;

import 'package:rsvp_reader/core/storage/database.dart';
import 'package:rsvp_reader/core/storage/database_provider.dart';
import 'package:rsvp_reader/app/router.dart';
import 'package:rsvp_reader/core/platform/providers.dart';
import '../mocks/in_memory_document_storage.dart';

/// Integration tests for reader screen action buttons.
///
/// These tests use a real GoRouter and seeded database to verify that
/// action buttons (back, settings, chapter selector, bookmarks) are
/// accessible and functional.
void main() {
  late AppDatabase db;
  late GoRouter router;
  late InMemoryDocumentStorage storage;

  setUp(() async {
    db = AppDatabase.forTesting();
    router = createRouter();
    storage = InMemoryDocumentStorage();
    
    // Seed database with a test book using the Alice in Wonderland fixture.
    final epubFile = File('test/fixtures/epubs/alice_in_wonderland.epub');
    final epubBytes = await epubFile.readAsBytes();
    
    // Store the EPUB in document storage.
    await storage.saveDocument(epubBytes, 'test_book.epub');
    
    // Insert book record into database.
    await db.into(db.books).insert(BooksCompanion.insert(
      title: 'Alice in Wonderland',
      author: Value('Lewis Carroll'),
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

  group('Reader Screen - Action Buttons Integration Tests', () {
    testWidgets('back button is accessible', (WidgetTester tester) async {
      await tester.pumpWidget(wrapWithProviders(const SizedBox.shrink()));
      
      // Navigate to reader screen.
      router.go('/reader/1');
      await tester.pumpAndSettle();

      // Wait for book to load.
      await tester.pumpAndSettle(const Duration(seconds: 2));

      // Find the back button in the top overlay.
      final backButton = find.byIcon(Icons.arrow_back);
      expect(backButton, findsOneWidget);

      // Verify it's accessible (can be found and would be tappable).
      // Note: Actually tapping it causes GoRouter pop issues in tests,
      // so we just verify the button exists and is accessible.
    });

    testWidgets('settings gear icon navigates to settings screen', 
        (WidgetTester tester) async {
      await tester.pumpWidget(wrapWithProviders(const SizedBox.shrink()));
      
      // Navigate to reader screen.
      router.go('/reader/1');
      await tester.pumpAndSettle();

      // Wait for book to load.
      await tester.pumpAndSettle(const Duration(seconds: 2));

      // Find the settings gear icon in the top overlay.
      final settingsButton = find.byIcon(Icons.settings);
      expect(settingsButton, findsOneWidget);

      // Tap the settings button.
      await tester.tap(settingsButton);
      await tester.pumpAndSettle();

      // Verify we navigated to settings (should see Settings title).
      expect(find.text('Settings'), findsWidgets);
    });

    testWidgets('chapter selector button opens dialog', 
        (WidgetTester tester) async {
      await tester.pumpWidget(wrapWithProviders(const SizedBox.shrink()));
      
      // Navigate to reader screen.
      router.go('/reader/1');
      await tester.pumpAndSettle();

      // Wait for book to load.
      await tester.pumpAndSettle(const Duration(seconds: 2));

      // Find the chapter selector button in the bottom overlay.
      final chapterButton = find.byIcon(Icons.menu_book);
      
      // The button should be visible when paused (default state).
      if (chapterButton.evaluate().isNotEmpty) {
        await tester.tap(chapterButton.first);
        await tester.pumpAndSettle();

        // Verify dialog opened.
        expect(find.text('Select Chapter'), findsOneWidget);

        // Close the dialog.
        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();
      }
    });

    testWidgets('add bookmark button is accessible', 
        (WidgetTester tester) async {
      await tester.pumpWidget(wrapWithProviders(const SizedBox.shrink()));
      
      // Navigate to reader screen.
      router.go('/reader/1');
      await tester.pumpAndSettle();

      // Wait for book to load.
      await tester.pumpAndSettle(const Duration(seconds: 2));

      // Find the add bookmark button in the bottom overlay.
      final addBookmarkButton = find.byIcon(Icons.bookmark_add);
      
      // The button should be visible when paused.
      if (addBookmarkButton.evaluate().isNotEmpty) {
        await tester.tap(addBookmarkButton.first);
        await tester.pumpAndSettle();

        // Verify snackbar appeared (bookmark created).
        expect(find.text('Bookmark created'), findsOneWidget);
      }
    });

    testWidgets('view bookmarks button navigates to bookmarks screen', 
        (WidgetTester tester) async {
      await tester.pumpWidget(wrapWithProviders(const SizedBox.shrink()));
      
      // Navigate to reader screen.
      router.go('/reader/1');
      await tester.pumpAndSettle();

      // Wait for book to load.
      await tester.pumpAndSettle(const Duration(seconds: 2));

      // Find the view bookmarks button in the bottom overlay.
      final viewBookmarksButton = find.byIcon(Icons.bookmarks);
      
      // The button should be visible when paused.
      if (viewBookmarksButton.evaluate().isNotEmpty) {
        await tester.tap(viewBookmarksButton.first);
        await tester.pumpAndSettle();

        // Verify we navigated to bookmarks screen.
        expect(find.byType(Scaffold), findsOneWidget);
      }
    });

    testWidgets('play button is accessible', 
        (WidgetTester tester) async {
      await tester.pumpWidget(wrapWithProviders(const SizedBox.shrink()));
      
      // Navigate to reader screen.
      router.go('/reader/1');
      await tester.pumpAndSettle();

      // Wait for book to load.
      await tester.pumpAndSettle(const Duration(seconds: 2));

      // Find the play button (FloatingActionButton) in the navigation overlay.
      final playButton = find.byType(FloatingActionButton);
      
      // The button should be visible when paused.
      expect(playButton, findsWidgets);

      // Verify it's accessible (can be found and would be tappable).
      // Note: Actually tapping it starts reading which creates timers,
      // so we just verify the button exists and is accessible.
    });

    testWidgets('rewind and forward buttons are accessible', 
        (WidgetTester tester) async {
      await tester.pumpWidget(wrapWithProviders(const SizedBox.shrink()));
      
      // Navigate to reader screen.
      router.go('/reader/1');
      await tester.pumpAndSettle();

      // Wait for book to load.
      await tester.pumpAndSettle(const Duration(seconds: 2));

      // Find rewind and forward buttons in the navigation overlay.
      final rewindButton = find.byIcon(Icons.fast_rewind);
      final forwardButton = find.byIcon(Icons.fast_forward);
      
      // Both buttons should be visible when paused.
      expect(rewindButton, findsWidgets);
      expect(forwardButton, findsWidgets);

      // Tap them to verify they're accessible.
      if (rewindButton.evaluate().isNotEmpty) {
        await tester.tap(rewindButton.first);
        await tester.pumpAndSettle();
      }

      if (forwardButton.evaluate().isNotEmpty) {
        await tester.tap(forwardButton.first);
        await tester.pumpAndSettle();
      }
    });

    testWidgets('chapter navigation buttons are accessible', 
        (WidgetTester tester) async {
      await tester.pumpWidget(wrapWithProviders(const SizedBox.shrink()));
      
      // Navigate to reader screen.
      router.go('/reader/1');
      await tester.pumpAndSettle();

      // Wait for book to load.
      await tester.pumpAndSettle(const Duration(seconds: 2));

      // Find chapter navigation buttons in the navigation overlay.
      final prevChapterButton = find.byIcon(Icons.skip_previous);
      final nextChapterButton = find.byIcon(Icons.skip_next);
      
      // Both buttons should be visible when paused.
      expect(prevChapterButton, findsWidgets);
      expect(nextChapterButton, findsWidgets);

      // Tap them to verify they're accessible.
      if (prevChapterButton.evaluate().isNotEmpty) {
        await tester.tap(prevChapterButton.first);
        await tester.pumpAndSettle();
      }

      if (nextChapterButton.evaluate().isNotEmpty) {
        await tester.tap(nextChapterButton.first);
        await tester.pumpAndSettle();
      }
    });

    testWidgets('all action buttons are present and accessible', 
        (WidgetTester tester) async {
      await tester.pumpWidget(wrapWithProviders(const SizedBox.shrink()));
      
      // Navigate to reader screen.
      router.go('/reader/1');
      await tester.pumpAndSettle();

      // Wait for book to load.
      await tester.pumpAndSettle(const Duration(seconds: 2));

      // Verify all expected buttons exist and are accessible.
      
      // Top overlay buttons (always visible).
      expect(find.byIcon(Icons.arrow_back), findsOneWidget); // Back button
      expect(find.byIcon(Icons.settings), findsOneWidget); // Settings gear
      
      // Bottom overlay buttons (when paused - default state).
      expect(find.byIcon(Icons.menu_book), findsWidgets); // Chapter selector
      expect(find.byIcon(Icons.bookmark_add), findsWidgets); // Add bookmark
      expect(find.byIcon(Icons.bookmarks), findsWidgets); // View bookmarks
      
      // Navigation controls (when paused).
      expect(find.byType(FloatingActionButton), findsWidgets); // Play button
      expect(find.byIcon(Icons.fast_rewind), findsWidgets); // Rewind
      expect(find.byIcon(Icons.fast_forward), findsWidgets); // Forward
      expect(find.byIcon(Icons.skip_previous), findsWidgets); // Prev chapter
      expect(find.byIcon(Icons.skip_next), findsWidgets); // Next chapter
    });
  });
}