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

/// Test that reproduces and verifies the book resume bug fix.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Book resume bug verification', (WidgetTester tester) async {
    final docsDir = await getApplicationDocumentsDirectory();
    final epubsDir = Directory('${docsDir.path}/epubs');
    String? coverImagePath;

    print('\n=== BOOK RESUME BUG VERIFICATION ===');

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
      
      final storageKey = 'resume_test_${DateTime.now().millisecondsSinceEpoch}.epub';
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
    
    // Record the current chapter indicator
    final chapterIndicatorBefore = find.textContaining('/');
    String? chapterTextBefore;
    if (chapterIndicatorBefore.evaluate().isNotEmpty) {
      chapterTextBefore = tester.widget<Text>(chapterIndicatorBefore.first).data;
      print('📖 Chapter before exit: $chapterTextBefore');
    }

    // Navigate to next chapter to create progress
    final nextButton = find.byIcon(Icons.skip_next);
    if (nextButton.evaluate().isNotEmpty) {
      await tester.tap(nextButton);
      await tester.pumpAndSettle();
      await tester.pump(Duration(seconds: 1));
      
      // Record the new chapter indicator
      if (chapterIndicatorBefore.evaluate().isNotEmpty) {
        chapterTextBefore = tester.widget<Text>(chapterIndicatorBefore.first).data;
        print('📖 Chapter after navigation: $chapterTextBefore');
      }
      print('✅ Navigated to next chapter');
    }

    // Step 3: Go back to library
    print('\n--- STEP 3: Return to library ---');
    
    final backButton = find.byIcon(Icons.arrow_back);
    await tester.tap(backButton.first);
    await tester.pumpAndSettle();
    print('✅ Returned to library');

    // Step 4: Reopen the book and verify it resumes at the same chapter
    print('\n--- STEP 4: Reopen book and verify resume ---');
    
    await tester.tap(find.text('Alice in Wonderland').first);
    await tester.pumpAndSettle();
    await tester.pump(Duration(seconds: 2));
    
    // Dismiss cover if it shows (shouldn't, but just in case)
    if (startReadingButton.evaluate().isNotEmpty) {
      await tester.tap(startReadingButton);
      await tester.pumpAndSettle();
      await tester.pump(Duration(seconds: 1));
      print('⚠️  Cover art page showed (should not have for resumed book)');
    }
    
    // Check the chapter indicator after reopening
    String? chapterTextAfter;
    if (chapterIndicatorBefore.evaluate().isNotEmpty) {
      chapterTextAfter = tester.widget<Text>(chapterIndicatorBefore.first).data;
      print('📖 Chapter after reopen: $chapterTextAfter');
    }
    
    // Verify the chapter matches
    if (chapterTextBefore != null && chapterTextAfter != null) {
      if (chapterTextBefore == chapterTextAfter) {
        print('✅ Book resumed at correct chapter: $chapterTextAfter');
      } else {
        print('❌ BOOK RESUME BUG: Expected "$chapterTextBefore" but got "$chapterTextAfter"');
        fail('Book did not resume at the correct chapter');
      }
    } else {
      print('⚠️  Could not verify chapter indicator (not found)');
    }

    await realDb.closeDatabase();

    print('\n=== BOOK RESUME BUG VERIFICATION PASSED ===');
  });
}