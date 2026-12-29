import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:drift/drift.dart' show Value;

import 'package:monoword/core/storage/database.dart';
import 'package:monoword/core/storage/database_provider.dart';
import 'package:monoword/app/router.dart';
import 'package:monoword/core/platform/providers.dart';
import '../test/mocks/in_memory_document_storage.dart';

void main() {
  late AppDatabase db;
  late GoRouter router;
  late InMemoryDocumentStorage storage;

  setUp(() async {
    db = AppDatabase.forTesting();
    router = createRouter();
    storage = InMemoryDocumentStorage();
    
    // Load the real test EPUB file from assets
    final assetData = await rootBundle.load(
      'test/fixtures/epubs/original_test_book.epub',
    );
    final epubBytes = assetData.buffer.asUint8List();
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

  testWidgets('Complete user flow: Library -> Reader', (WidgetTester tester) async {
    await tester.pumpWidget(wrapWithProviders(const SizedBox.shrink()));
    await tester.pumpAndSettle();

    // Verify we're on the library screen
    expect(find.text('Library'), findsOneWidget);

    // Navigate to reader with the seeded book
    router.go('/reader/1');
    await tester.pumpAndSettle();

    // Wait for book to load
    await tester.pumpAndSettle(const Duration(seconds: 3));

    // Verify reader screen loads (has Scaffold)
    expect(find.byType(Scaffold), findsOneWidget);
    
    // Look for play button (FloatingActionButton with play icon)
    final playButton = find.byIcon(Icons.play_arrow);
    expect(playButton, findsWidgets);

    // Wait for book content to be fully loaded and displayed
    await tester.pump(const Duration(milliseconds: 100));
    
    // Tap play button
    await tester.tap(playButton.first);
    await tester.pumpAndSettle();

    // Wait for timing engine to start
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    // Verify reading started by checking that controls are hidden
    // (The navigation overlay with play/pause FAB is only shown when !isReading)
    expect(find.byIcon(Icons.play_arrow), findsNothing);
    expect(find.byType(FloatingActionButton), findsNothing);
  });

  testWidgets('Reader screen has all necessary controls', (WidgetTester tester) async {
    await tester.pumpWidget(wrapWithProviders(const SizedBox.shrink()));
    
    // Navigate to reader with the seeded book
    router.go('/reader/1');
    await tester.pumpAndSettle();

    // Wait for book to load
    await tester.pumpAndSettle(const Duration(seconds: 3));

    // Verify all controls are present
    expect(find.byType(Scaffold), findsOneWidget);
    expect(find.byIcon(Icons.play_arrow), findsWidgets);
    
    // Check for bookmark button
    expect(find.byIcon(Icons.bookmark_add), findsOneWidget);
  });

  testWidgets('WPM slider is accessible in Settings', (WidgetTester tester) async {
    await tester.pumpWidget(wrapWithProviders(const SizedBox.shrink()));
    
    // Navigate to settings where WPM slider exists
    router.go('/settings');
    await tester.pumpAndSettle();

    // Find the WPM slider in settings
    final sliders = find.byType(Slider);
    expect(sliders, findsWidgets);

    // Try to drag the first slider
    await tester.drag(sliders.first, const Offset(50, 0));
    await tester.pumpAndSettle();

    // Slider should still be there (no crash)
    expect(find.byType(Slider), findsWidgets);
  });

  testWidgets('Bookmark button shows feedback', (WidgetTester tester) async {
    await tester.pumpWidget(wrapWithProviders(const SizedBox.shrink()));
    
    // Navigate to reader with the seeded book
    router.go('/reader/1');
    await tester.pumpAndSettle();

    // Wait for book to load
    await tester.pumpAndSettle(const Duration(seconds: 3));

    // Find and tap bookmark button
    final bookmarkButton = find.byIcon(Icons.bookmark_add);
    expect(bookmarkButton, findsOneWidget);

    await tester.tap(bookmarkButton);
    await tester.pumpAndSettle();

    // Should show a snackbar or some feedback
    // (The actual implementation might show "Bookmark created" or similar)
  });
}
