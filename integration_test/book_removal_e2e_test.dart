import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path_provider/path_provider.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:rsvp_reader/core/storage/database.dart';
import 'package:rsvp_reader/core/storage/database_provider.dart';
import 'package:rsvp_reader/app/router.dart';
import 'package:rsvp_reader/features/epub_import/application/epub_parser_service.dart';
import 'package:rsvp_reader/core/platform/providers.dart';

// ignore_for_file: avoid_print

/// Test that verifies book removal works end-to-end.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Book removal end-to-end test', (WidgetTester tester) async {
    final docsDir = await getApplicationDocumentsDirectory();
    final epubsDir = Directory('${docsDir.path}/epubs');
    String? coverImagePath;
    String? storageKey;

    print('\n=== BOOK REMOVAL END-TO-END TEST ===');

    // Step 1: Import a book
    print('\n--- STEP 1: Import book ---');
    
    final assetData = await rootBundle.load(
      'test/fixtures/epubs/alice_in_wonderland.epub',
    );
    final epubBytes = assetData.buffer.asUint8List();

    final db = AppDatabase();
    
    try {
      if (!epubsDir.existsSync()) {
        epubsDir.createSync(recursive: true);
      }
      
      storageKey = 'removal_test_${DateTime.now().millisecondsSinceEpoch}.epub';
      final epubFile = File('${epubsDir.path}/$storageKey');
      await epubFile.writeAsBytes(epubBytes);
      
      // Parse the EPUB to extract cover
      final parser = EpubParserService();
      final book = await parser.parse(epubBytes);
      
      // Save cover if present
      if (book.coverImageBytes != null) {
        try {
          final storage = FileSystemDocumentStorage();
          coverImagePath = await storage.saveDocument(
            book.coverImageBytes!,
            'cover_$storageKey',
          );
          print('✅ Cover saved: $coverImagePath');
        } catch (e) {
          print('⚠️  Failed to save cover: $e');
        }
      }
      
      // Insert into database
      final bookId = await db.insertBook(
        BooksCompanion.insert(
          title: 'Alice in Wonderland',
          author: const Value('Lewis Carroll'),
          storageKey: storageKey,
          coverImagePath: Value(coverImagePath),
        ),
      );
      print('✅ Book imported with ID: $bookId');
      
    } finally {
      await db.closeDatabase();
    }

    // Step 2: Verify book appears in library
    print('\n--- STEP 2: Verify book in library ---');
    
    final realDb = AppDatabase();
    
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(realDb),
        ],
        child: MaterialApp.router(
          routerConfig: createRouter(),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Alice in Wonderland'), findsWidgets);
    print('✅ Book appears in library');

    // Step 3: Remove the book via long-press menu
    print('\n--- STEP 3: Remove book via UI ---');
    
    await tester.longPress(find.text('Alice in Wonderland').first);
    await tester.pumpAndSettle();
    await tester.pump(Duration(milliseconds: 500));
    
    // Tap "Remove from Library"
    await tester.tap(find.text('Remove from Library'));
    await tester.pumpAndSettle();
    await tester.pump(Duration(milliseconds: 500));
    
    // Tap "Remove" to confirm
    await tester.tap(find.text('Remove'));
    await tester.pumpAndSettle();
    await tester.pump(Duration(seconds: 2));
    
    // Step 4: Verify book is GONE from library
    print('\n--- STEP 4: Verify book removed ---');
    
    final bookStillExists = find.text('Alice in Wonderland').evaluate().isNotEmpty;
    expect(bookStillExists, false);
    print('✅ Book successfully removed from library UI');

    // Step 5: Verify files are deleted
    print('\n--- STEP 5: Verify files deleted ---');
    
    final epubFile = File('${epubsDir.path}/$storageKey');
    final epubExists = await epubFile.exists();
    expect(epubExists, false);
    print('✅ EPUB file deleted');
    
    if (coverImagePath != null) {
      final coverFile = File('${epubsDir.path}/$coverImagePath');
      final coverExists = await coverFile.exists();
      expect(coverExists, false);
      print('✅ Cover image file deleted');
    }

    // Step 6: Verify database entry is deleted
    print('\n--- STEP 6: Verify database cleanup ---');
    
    final verifyDb = AppDatabase();
    try {
      final books = await verifyDb.getAllBooks();
      final bookInDb = books.any((b) => b.title == 'Alice in Wonderland');
      expect(bookInDb, false);
      print('✅ Database entry deleted');
      
      // Note: We can't easily verify related data deletion without knowing the exact bookId
      // The deleteBook method handles this via foreign key constraints
    } finally {
      await verifyDb.closeDatabase();
    }

    await realDb.closeDatabase();

    print('\n=== BOOK REMOVAL END-TO-END TEST PASSED ===');
  });
}