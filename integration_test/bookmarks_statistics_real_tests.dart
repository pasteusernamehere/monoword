import 'dart:typed_data';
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

/// Real widget-rendering integration tests for Bookmarks and Statistics screens.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;
  late GoRouter router;
  late InMemoryDocumentStorage storage;

  setUp(() async {
    db = AppDatabase.forTesting();
    router = createRouter();
    storage = InMemoryDocumentStorage();
    
    // Seed database with a test book (using minimal in-memory data).
    await storage.saveDocument(Uint8List.fromList([0x50, 0x4B]), 'test_book.epub');
    
    final bookId = await db.into(db.books).insert(BooksCompanion.insert(
      title: 'Test Book',
      author: Value('Test Author'),
      storageKey: 'test_book.epub',
    ));

    // Add a bookmark at chapter 2, word 50.
    await db.into(db.bookmarks).insert(BookmarksCompanion.insert(
      bookId: bookId,
      chapterIndex: 2,
      wordIndex: 50,
      description: const Value('Test bookmark'),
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

  group('BookmarksListScreen - Real Widget Tests', () {
    testWidgets('displays bookmark cards when bookmarks exist', 
        (WidgetTester tester) async {
      await tester.pumpWidget(wrapWithProviders(const SizedBox.shrink()));
      
      // Navigate to bookmarks screen.
      router.go('/bookmarks/1');
      await tester.pumpAndSettle();

      // Wait for bookmarks to load.
      await tester.pump(const Duration(milliseconds: 100));

      // Verify bookmark cards are displayed
      expect(find.text('Bookmarks'), findsOneWidget);
      expect(find.text('Chapter 3, Word 50'), findsOneWidget);
      expect(find.text('Test bookmark'), findsOneWidget);
      
      // Verify delete buttons are present
      expect(find.byIcon(Icons.delete_outline), findsOneWidget);
    });

    testWidgets('can tap delete button on bookmark', 
        (WidgetTester tester) async {
      await tester.pumpWidget(wrapWithProviders(const SizedBox.shrink()));
      
      // Navigate to bookmarks screen.
      router.go('/bookmarks/1');
      await tester.pumpAndSettle();

      // Wait for bookmarks to load.
      await tester.pump(const Duration(milliseconds: 100));

      // Verify bookmark is displayed
      expect(find.text('Chapter 3, Word 50'), findsOneWidget);
      
      // Tap delete button
      final deleteButton = find.byIcon(Icons.delete_outline);
      expect(deleteButton, findsOneWidget);
      
      await tester.tap(deleteButton);
      await tester.pumpAndSettle();

      // Verify bookmark is removed and empty state is shown
      expect(find.text('No bookmarks yet'), findsOneWidget);
    });
  });

  group('StatisticsScreen - Real Widget Tests', () {
    testWidgets('displays empty state with correct text and icons', 
        (WidgetTester tester) async {
      await tester.pumpWidget(wrapWithProviders(const SizedBox.shrink()));
      
      // Navigate to statistics screen.
      router.go('/statistics');
      await tester.pumpAndSettle();

      // Verify empty state elements are visible
      expect(find.text('Reading Statistics'), findsOneWidget);
      expect(find.text('No reading data yet'), findsOneWidget);
      expect(find.text('Start reading to see your statistics here'), 
          findsOneWidget);
      expect(find.byIcon(Icons.bar_chart), findsOneWidget);
    });

    testWidgets('displays app bar with correct title', 
        (WidgetTester tester) async {
      await tester.pumpWidget(wrapWithProviders(const SizedBox.shrink()));
      
      // Navigate to statistics screen.
      router.go('/statistics');
      await tester.pumpAndSettle();

      // Verify app bar is present with correct title
      expect(find.byType(AppBar), findsOneWidget);
      expect(find.text('Reading Statistics'), findsOneWidget);
    });
  });

  group('Screen Navigation Integration', () {
    testWidgets('can navigate between Library and Settings', 
        (WidgetTester tester) async {
      await tester.pumpWidget(wrapWithProviders(const SizedBox.shrink()));
      
      // Start on library
      expect(find.text('Library'), findsOneWidget);

      // Navigate to settings
      final settingsIcon = find.byIcon(Icons.settings);
      await tester.tap(settingsIcon);
      await tester.pumpAndSettle(const Duration(milliseconds: 500));

      expect(find.text('Settings'), findsOneWidget);

      // Navigate back
      final backButton = find.byIcon(Icons.arrow_back);
      await tester.tap(backButton);
      await tester.pumpAndSettle(const Duration(milliseconds: 500));

      expect(find.text('Library'), findsOneWidget);
    });
  });
}