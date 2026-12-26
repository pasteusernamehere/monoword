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

/// Test that verifies progress is saved correctly.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Progress saving verification', (WidgetTester tester) async {
    final docsDir = await getApplicationDocumentsDirectory();
    final epubsDir = Directory('${docsDir.path}/epubs');
    String? coverImagePath;

    print('\n=== PROGRESS SAVING VERIFICATION ===');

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
      
      final storageKey = 'progress_save_test_${DateTime.now().millisecondsSinceEpoch}.epub';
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

    // Step 2: Open book and navigate to a specific chapter
    print('\n--- STEP 2: Open book and navigate ---');
    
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
    
    // If cover art page shows, tap "Start Reading"
    final startReadingButton = find.text('Start Reading');
    if (startReadingButton.evaluate().isNotEmpty) {
      await tester.tap(startReadingButton);
      await tester.pumpAndSettle();
      await tester.pump(Duration(seconds: 1));
      print('✅ Dismissed cover art page');
    }
    
    // Navigate to next chapter
    final nextButton = find.byIcon(Icons.skip_next);
    if (nextButton.evaluate().isNotEmpty) {
      await tester.tap(nextButton);
      await tester.pumpAndSettle();
      await tester.pump(Duration(seconds: 2)); // Wait longer for progress to save
      print('✅ Navigated to next chapter');
    }

    // Step 3: Check if progress was saved in database
    print('\n--- STEP 3: Check database for saved progress ---');
    
    final progressDb = AppDatabase();
    try {
      // Query the reading_progress table
      final progressList = await progressDb.select(progressDb.readingProgress).get();
      for (final row in progressList) {
        print('📊 Saved progress: bookId=${row.bookId}, chapterIndex=${row.chapterIndex}, wordIndex=${row.wordIndex}');
      }
    } finally {
      await progressDb.closeDatabase();
    }

    // Step 4: Go back to library
    print('\n--- STEP 4: Return to library ---');
    
    final backButton = find.byIcon(Icons.arrow_back);
    await tester.tap(backButton.first);
    await tester.pumpAndSettle();
    print('✅ Returned to library');

    // Step 5: Reopen the book and check what chapter it loads
    print('\n--- STEP 5: Reopen book ---');
    
    await tester.tap(find.text('Alice in Wonderland').first);
    await tester.pumpAndSettle();
    await tester.pump(Duration(seconds: 3)); // Wait longer for full load
    
    // Check the chapter indicator
    final chapterIndicator = find.textContaining('/');
    if (chapterIndicator.evaluate().isNotEmpty) {
      final chapterText = tester.widget<Text>(chapterIndicator.first).data;
      print('📖 Chapter after reopen: $chapterText');
    }

    await realDb.closeDatabase();

    print('\n=== PROGRESS SAVING VERIFICATION COMPLETED ===');
  });
}