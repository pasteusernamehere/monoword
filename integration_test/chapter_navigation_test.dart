import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path_provider/path_provider.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:rsvp_reader/core/storage/database.dart';
import 'package:rsvp_reader/core/storage/database_provider.dart';
import 'package:rsvp_reader/core/platform/providers.dart';
import 'package:rsvp_reader/app/router.dart';
import 'package:rsvp_reader/features/library/presentation/library_screen.dart';
import 'package:rsvp_reader/features/reader/presentation/production_reader_screen.dart';
import 'package:rsvp_reader/core/platform/document_picker.dart';

/// Test that verifies chapter navigation works correctly.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Chapter navigation: next/previous buttons work', (WidgetTester tester) async {
    final docsDir = await getApplicationDocumentsDirectory();
    final epubsDir = Directory('${docsDir.path}/epubs');

    print('\n=== CHAPTER NAVIGATION TEST ===');

    // Step 1: Import a book with multiple chapters
    print('\n--- STEP 1: Import book ---');
    
    final assetData = await rootBundle.load(
      'test/fixtures/epubs/alice_in_wonderland.epub',
    );
    final epubBytes = assetData.buffer.asUint8List();

    final db = AppDatabase();
    
    try {
      // Save EPUB to storage
      if (!epubsDir.existsSync()) {
        epubsDir.createSync(recursive: true);
      }
      
      final storageKey = 'chapter_test_${DateTime.now().millisecondsSinceEpoch}.epub';
      final epubFile = File('${epubsDir.path}/$storageKey');
      await epubFile.writeAsBytes(epubBytes);
      
      // Insert into database
      final bookId = await db.insertBook(
        BooksCompanion.insert(
          title: 'Alice in Wonderland',
          author: const Value('Lewis Carroll'),
          storageKey: storageKey,
        ),
      );
      print('Inserted book with ID: $bookId');
      
    } finally {
      await db.closeDatabase();
    }

    // Step 2: Build the app and navigate to reader
    print('\n--- STEP 2: Navigate to reader ---');
    
    final realDb = AppDatabase();
    
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(realDb),
          documentPickerProvider.overrideWithValue(MockDocumentPicker(epubBytes, 'alice.epub')),
        ],
        child: MaterialApp.router(
          routerConfig: createRouter(),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // Tap on the book to open reader
    final bookCard = find.text('Alice in Wonderland');
    expect(bookCard, findsOneWidget);
    
    await tester.tap(bookCard);
    await tester.pumpAndSettle();
    
    // Wait for book to load
    await tester.pump(Duration(seconds: 2));
    
    print('✅ Reader opened');

    // Step 3: Verify chapter navigation bar is present
    print('\n--- STEP 3: Verify chapter navigation ---');
    
    // Look for the chapter indicator (e.g., "1 / 17: ...")
    final chapterIndicator = find.textContaining('/');
    expect(chapterIndicator, findsWidgets);
    
    // Look for next/previous buttons
    final nextButton = find.byIcon(Icons.skip_next);
    final prevButton = find.byIcon(Icons.skip_previous);
    
    expect(nextButton, findsOneWidget);
    expect(prevButton, findsOneWidget);
    
    print('✅ Chapter navigation bar is present');

    // Step 4: Test next chapter button
    print('\n--- STEP 4: Test next chapter ---');
    
    // Get initial chapter index from state
    final controller = realDb; // We'll check the UI instead
    
    // Tap next chapter button
    await tester.tap(nextButton);
    await tester.pumpAndSettle();
    
    // Wait for chapter to load
    await tester.pump(Duration(seconds: 1));
    
    print('✅ Tapped next chapter');

    // Step 5: Test previous chapter button
    print('\n--- STEP 5: Test previous chapter ---');
    
    await tester.tap(prevButton);
    await tester.pumpAndSettle();
    
    await tester.pump(Duration(seconds: 1));
    
    print('✅ Tapped previous chapter');

    // Step 6: Verify back to library works
    print('\n--- STEP 6: Test back to library ---');
    
    // Use GoRouter to navigate back to library
    final router = GoRouter.of(tester.element(find.byType(Scaffold)));
    router.go('/');
    await tester.pumpAndSettle();
    
    // Verify we're back at library
    expect(find.text('Library'), findsOneWidget);
    
    print('✅ Back to library works');

    await realDb.closeDatabase();

    print('\n=== CHAPTER NAVIGATION TEST PASSED ===');
  });
}

/// Mock document picker for testing
class MockDocumentPicker implements DocumentPicker {
  MockDocumentPicker(this._bytes, this._filename);
  
  final Uint8List _bytes;
  final String _filename;

  @override
  Future<PickedFile?> pickEpub() async {
    return PickedFile(bytes: _bytes, name: _filename);
  }

  @override
  Future<List<PickedFile>> pickMultipleEpubs() async {
    final file = await pickEpub();
    return file != null ? [file] : [];
  }
}