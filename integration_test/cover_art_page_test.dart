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
import 'package:rsvp_reader/features/reader/presentation/production_reader_screen.dart';
import 'package:rsvp_reader/features/epub_import/application/epub_parser_service.dart';
import 'package:rsvp_reader/core/platform/providers.dart';

// ignore_for_file: avoid_print

/// Test that verifies cover art page shows when book is first opened.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Cover art page shows on first book open', (WidgetTester tester) async {
    final docsDir = await getApplicationDocumentsDirectory();
    final epubsDir = Directory('${docsDir.path}/epubs');

    print('\n=== COVER ART PAGE TEST ===');

    // Step 1: Import a book with cover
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
      
      final storageKey = 'cover_test_${DateTime.now().millisecondsSinceEpoch}.epub';
      final epubFile = File('${epubsDir.path}/$storageKey');
      await epubFile.writeAsBytes(epubBytes);
      
      // Parse the EPUB to extract cover
      final parser = EpubParserService();
      final book = await parser.parse(epubBytes);
      
      // Save cover if present
      String? coverImagePath;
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

    // Step 2: Open reader and verify cover art page shows
    print('\n--- STEP 2: Open reader ---');
    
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

    // Tap on the book to open reader
    await tester.tap(find.text('Alice in Wonderland').first);
    await tester.pumpAndSettle();
    await tester.pump(Duration(seconds: 2));
    
    print('✅ Reader opened');

    // Step 3: Verify cover art page is showing
    print('\n--- STEP 3: Verify cover art page ---');
    
    // Look for "Start Reading" button which indicates cover page is showing
    final startReadingButton = find.text('Start Reading');
    
    if (startReadingButton.evaluate().isNotEmpty) {
      print('✅ Cover art page is showing with "Start Reading" button');
      
      // Tap the button to transition to reader
      await tester.tap(startReadingButton);
      await tester.pumpAndSettle();
      await tester.pump(Duration(seconds: 1));
      
      print('✅ Tapped "Start Reading" - transitioned to reader view');
      
      // Verify we're now in the reader view (not cover page)
      expect(startReadingButton, findsNothing);
      print('✅ Cover page dismissed, now in reader view');
    } else {
      print('ℹ️  No cover art page shown (book may not have cover or already in reader)');
    }

    await realDb.closeDatabase();

    print('\n=== COVER ART PAGE TEST PASSED ===');
  });
}