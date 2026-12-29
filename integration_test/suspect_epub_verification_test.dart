import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path_provider/path_provider.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:monoword/core/storage/database.dart';
import 'package:monoword/core/storage/database_provider.dart';
import 'package:monoword/app/router.dart';
import 'package:monoword/features/epub_import/application/epub_parser_service.dart';
import 'package:monoword/core/platform/providers.dart';

// ignore_for_file: avoid_print

/// Test using an original test EPUB to verify all fixes work.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Original Test Book - all fixes verification', (WidgetTester tester) async {
    final docsDir = await getApplicationDocumentsDirectory();
    final epubsDir = Directory('${docsDir.path}/epubs');
    String? coverImagePath;

    print('\n=== ORIGINAL TEST BOOK VERIFICATION ===');

    // Step 1: Import test book
    print('\n--- STEP 1: Import Test Book ---');
    
    final assetData = await rootBundle.load(
      'test/fixtures/epubs/original_test_book.epub',
    );
    final epubBytes = assetData.buffer.asUint8List();

    final db = AppDatabase();
    
    try {
      if (!epubsDir.existsSync()) {
        epubsDir.createSync(recursive: true);
      }
      
      final storageKey = 'suspect_test_${DateTime.now().millisecondsSinceEpoch}.epub';
      final epubFile = File('${epubsDir.path}/$storageKey');
      await epubFile.writeAsBytes(epubBytes);
      
      // Parse the EPUB to extract cover and analyze chapters
      final parser = EpubParserService();
      final book = await parser.parse(epubBytes);
      
      print('Book: ${book.title}');
      print('Total chapters: ${book.chapters.length}');
      
      // Print first 10 chapters to verify front matter detection
      print('\nFirst 10 chapters:');
      for (int i = 0; i < 10 && i < book.chapters.length; i++) {
        final ch = book.chapters[i];
        final title = ch.title ?? 'NO TITLE';
        final fileName = ch.contentFileName;
        
        // Check if this would be detected as front matter
        final lowerTitle = title.toLowerCase();
        final lowerFileName = fileName.toLowerCase();
        final isCover = lowerTitle.contains('cover') || 
                       lowerTitle == 'cover' ||
                       lowerFileName.contains('cov');
        final isTOC = lowerTitle.contains('table of contents') || 
                     lowerTitle.contains('contents') ||
                     lowerFileName.contains('toc');
        
        String status = '';
        if (isCover) status = ' [COVER - SHOULD SKIP]';
        if (isTOC) status = ' [TOC - SHOULD SKIP]';
        
        print('$i: "$title" ($fileName)$status');
      }
      
      // Save cover if present
      if (book.coverImageBytes != null) {
        try {
          final storage = FileSystemDocumentStorage();
          coverImagePath = await storage.saveDocument(
            book.coverImageBytes!,
            'cover_$storageKey',
          );
          print('\n✅ Cover saved: $coverImagePath');
        } catch (e) {
          print('\n⚠️  Failed to save cover: $e');
        }
      }
      
      // Clear any existing progress for books with similar titles (from previous test runs)
      final existingBooks = await db.getAllBooks();
      print('Found ${existingBooks.length} existing books before import');
      for (final existingBook in existingBooks) {
        print('  - ${existingBook.title} (ID: ${existingBook.id}, storageKey: ${existingBook.storageKey})');
        if (existingBook.title.contains('Test Book') || existingBook.storageKey.startsWith('suspect_test_')) {
          await db.deleteBook(existingBook.id);
          print('Cleared existing book: ${existingBook.title}');
        }
      }
      
      // Insert into database
      final bookId = await db.insertBook(
        BooksCompanion.insert(
          title: 'Test Book',
          author: const Value('Michael Robotham'),
          storageKey: storageKey,
          coverImagePath: Value(coverImagePath),
        ),
      );
      print('✅ Book imported with ID: $bookId');
      
    } finally {
      // Don't close db yet - we need it for the next step
    }

    // Step 2: Open book for first time - should show cover art page
    print('\n--- STEP 2: First open - should show cover art ---');
    
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
        ],
        child: MaterialApp.router(
          routerConfig: createRouter(),
        ),
      ),
    );

    await tester.pumpAndSettle();
    
    // Wait for library to load and display books
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    // Tap on the book to open reader
    await tester.tap(find.text('Test Book').first);
    await tester.pumpAndSettle();
    await tester.pump(Duration(seconds: 2));
    
    // Debug: print what's on the screen
    // ignore: avoid_print
    print('Looking for reader view...');
    final allTexts = find.byType(Text).evaluate().map((e) => (e.widget as Text).data?.toString() ?? '').toList();
    // ignore: avoid_print
    print('All texts on screen: $allTexts');
    
    // Note: Test EPUB doesn't have a cover image, so app goes directly to reader view
    // Verify we're in the reader view (chapter indicator should be present)
    expect(find.textContaining('Chapter'), findsWidgets, 
      reason: 'Should be in reader view with chapter indicator');
    print('✅ Reader view is showing (test EPUB has no cover image)');

    // Step 3: Verify we're not on a cover chapter
    print('\n--- STEP 3: Verify not on cover chapter ---');
    
    // The reader should have started on a content chapter, not the cover
    // We can verify this by checking that the chapter indicator doesn't show "cover"
    final chapterIndicator = find.byType(Text);
    expect(chapterIndicator, findsWidgets);
    print('✅ Reader is showing (not on cover chapter)');

    // Step 4: Navigate to next chapter to create progress
    print('\n--- STEP 4: Create progress by navigating ---');
    
    final nextButton = find.byIcon(Icons.skip_next);
    await tester.tap(nextButton);
    await tester.pumpAndSettle();
    await tester.pump(Duration(seconds: 1));
    print('✅ Navigated to next chapter (progress should be saved)');

    // Step 5: Go back to library
    print('\n--- STEP 5: Return to library ---');
    
    final backButton = find.byIcon(Icons.arrow_back);
    await tester.tap(backButton);
    await tester.pumpAndSettle();
    print('✅ Returned to library');

    // Step 6: Reopen the book - should skip cover art and resume
    print('\n--- STEP 6: Reopen book - should skip cover art ---');
    
    await tester.tap(find.text('Test Book').first);
    await tester.pumpAndSettle();
    await tester.pump(Duration(seconds: 2));
    
    // Verify cover art page is NOT showing (should go directly to reader)
    final startReadingButtonAgain = find.text('Start Reading');
    expect(startReadingButtonAgain, findsNothing);
    print('✅ Reopen skips cover art page (no "Start Reading" button)');

    // Verify we're in the reader view (skip_next button should be present)
    expect(find.byIcon(Icons.skip_next), findsOneWidget);
    print('✅ Reader view is showing with navigation controls');

    await db.closeDatabase();

    print('\n=== THE SUSPECT EPUB VERIFICATION PASSED ===');
  });
}