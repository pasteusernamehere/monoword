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

/// Tests that verify back navigation actually works by tapping buttons
/// and asserting the destination screens appear.
void main() {
  late AppDatabase db;
  late GoRouter router;
  late InMemoryDocumentStorage storage;

  setUp(() async {
    db = AppDatabase.forTesting();
    router = createRouter();
    storage = InMemoryDocumentStorage();
    
    // Seed database with a test book.
    final epubFile = File('test/fixtures/epubs/alice_in_wonderland.epub');
    final epubBytes = await epubFile.readAsBytes();
    
    await storage.saveDocument(epubBytes, 'test_book.epub');
    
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

  group('Back Navigation - Reader to Library', () {
    testWidgets('tapping back from reader returns to library', 
        (WidgetTester tester) async {
      await tester.pumpWidget(wrapWithProviders(const SizedBox.shrink()));
      
      // Start at library.
      router.go('/');
      await tester.pumpAndSettle();

      // Verify we're on library screen.
      expect(find.text('Alice in Wonderland'), findsOneWidget);

      // Tap on the book to navigate to reader.
      await tester.tap(find.text('Alice in Wonderland'));
      await tester.pumpAndSettle();

      // Wait for book to load.
      await tester.pumpAndSettle(const Duration(seconds: 2));

      // Verify we're on reader screen (back button should be visible).
      expect(find.byIcon(Icons.arrow_back), findsOneWidget);

      // Tap the back button.
      await tester.tap(find.byIcon(Icons.arrow_back));
      await tester.pumpAndSettle();

      // Verify we're back on library (book title should be visible again,
      // and reader-specific back button should be gone).
      expect(find.text('Alice in Wonderland'), findsOneWidget);
      expect(find.byIcon(Icons.arrow_back), findsNothing);
    });
  });

  group('Back Navigation - Settings to Reader', () {
    testWidgets('tapping back from settings returns to reader', 
        (WidgetTester tester) async {
      await tester.pumpWidget(wrapWithProviders(const SizedBox.shrink()));
      
      // Start at library.
      router.go('/');
      await tester.pumpAndSettle();

      // Navigate to reader.
      await tester.tap(find.text('Alice in Wonderland'));
      await tester.pumpAndSettle();

      // Wait for book to load.
      await tester.pumpAndSettle(const Duration(seconds: 2));

      // Verify we're on reader screen.
      expect(find.byIcon(Icons.settings), findsOneWidget);

      // Navigate to settings.
      await tester.tap(find.byIcon(Icons.settings));
      await tester.pumpAndSettle();

      // Verify we're on settings screen.
      expect(find.text('Settings'), findsWidgets);
      expect(find.byIcon(Icons.settings), findsNothing);

      // Tap the back button on settings screen.
      await tester.tap(find.byIcon(Icons.arrow_back).first);
      await tester.pumpAndSettle();

      // Verify we're back on reader screen (settings icon should be visible).
      expect(find.byIcon(Icons.settings), findsOneWidget);
      expect(find.text('Settings'), findsNothing);
    });
  });

  group('Back Navigation - Full Flow', () {
    testWidgets('complete flow: library → reader → settings → back → back', 
        (WidgetTester tester) async {
      await tester.pumpWidget(wrapWithProviders(const SizedBox.shrink()));
      
      // Start at library.
      router.go('/');
      await tester.pumpAndSettle();

      // Step 1: Verify we're on library.
      expect(find.text('Alice in Wonderland'), findsOneWidget);

      // Step 2: Navigate to reader.
      await tester.tap(find.text('Alice in Wonderland'));
      await tester.pumpAndSettle();
      await tester.pumpAndSettle(const Duration(seconds: 2));

      // Verify we're on reader (back button should be visible).
      expect(find.byIcon(Icons.arrow_back), findsOneWidget);

      // Step 3: Navigate to settings.
      await tester.tap(find.byIcon(Icons.settings));
      await tester.pumpAndSettle();

      // Verify we're on settings.
      expect(find.text('Settings'), findsWidgets);

      // Step 4: Go back to reader.
      await tester.tap(find.byIcon(Icons.arrow_back).first);
      await tester.pumpAndSettle();

      // Verify we're back on reader (back button should be visible again).
      expect(find.byIcon(Icons.arrow_back), findsOneWidget);
      expect(find.text('Settings'), findsNothing);

      // Step 5: Go back to library.
      await tester.tap(find.byIcon(Icons.arrow_back));
      await tester.pumpAndSettle();

      // Verify we're back on library (book title should be visible, 
      // and reader-specific back button should be gone).
      expect(find.text('Alice in Wonderland'), findsOneWidget);
      expect(find.byIcon(Icons.arrow_back), findsNothing);
    });
  });
}
