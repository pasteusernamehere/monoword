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
import 'package:monoword/features/reader/application/epub_reader_controller.dart';

// ignore_for_file: avoid_print

/// Test that verifies word-level resume with actual state assertions.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Word-level resume verification with state assertions', (WidgetTester tester) async {
    final docsDir = await getApplicationDocumentsDirectory();
    final epubsDir = Directory('${docsDir.path}/epubs');
    String? coverImagePath;
    Uint8List? coverImageBytes;

    print('\n=== WORD-LEVEL RESUME VERIFICATION WITH STATE ASSERTIONS ===');

    // Step 1: Import a book
    print('\n--- STEP 1: Import book ---');
    
    final assetData = await rootBundle.load(
      'test/fixtures/epubs/alice_in_wonderland.epub',
    );
    final epubBytes = assetData.buffer.asUint8List();

    final db = AppDatabase();
    int? importedBookId; // Capture for later verification
    
    try {
      if (!epubsDir.existsSync()) {
        epubsDir.createSync(recursive: true);
      }
      
      final storageKey = 'word_state_test_${DateTime.now().millisecondsSinceEpoch}.epub';
      final epubFile = File('${epubsDir.path}/$storageKey');
      await epubFile.writeAsBytes(epubBytes);
      
      // Parse the EPUB to extract cover
      final parser = EpubParserService();
      final book = await parser.parse(epubBytes);
      
      // Save cover if present
      if (book.coverImageBytes != null) {
        coverImageBytes = book.coverImageBytes;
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
      
      // Insert into database with cover image bytes
      importedBookId = await db.insertBook(
        BooksCompanion.insert(
          title: 'Alice in Wonderland',
          author: const Value('Lewis Carroll'),
          storageKey: storageKey,
          coverImagePath: Value(coverImagePath),
          coverImageBytes: Value(coverImageBytes),
        ),
      );
      print('✅ Book imported with ID: $importedBookId');
      
    } finally {
      await db.closeDatabase();
    }

    // Step 2: Create ProviderContainer to access state directly
    print('\n--- STEP 2: Open book and advance words (with state tracking) ---');
    
    final realDb = AppDatabase();
    final container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(realDb),
      ],
    );
    
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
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
    
    // Record initial word index from state
    final initialState = container.read(epubReaderControllerProvider);
    final initialWordIndex = initialState.currentWordIndex;
    final initialChapterIndex = initialState.currentChapterIndex;
    print('📖 Initial state: chapter=$initialChapterIndex, word=$initialWordIndex');

    // Advance words using seekToWord method directly on controller
    final controller = container.read(epubReaderControllerProvider.notifier);
    final targetWordIndex = initialWordIndex + 50;
    await controller.seekToWord(targetWordIndex);
    await tester.pumpAndSettle();
    await tester.pump(Duration(milliseconds: 100));
    
    // Record advanced word index from state
    final advancedState = container.read(epubReaderControllerProvider);
    final advancedWordIndex = advancedState.currentWordIndex;
    final advancedChapterIndex = advancedState.currentChapterIndex;
    print('📖 Advanced state: chapter=$advancedChapterIndex, word=$advancedWordIndex');
    
    expect(advancedWordIndex, greaterThan(initialWordIndex));
    print('✅ Words advanced successfully ($initialWordIndex → $advancedWordIndex)');

    // Step 3: Hit back button (should save exact word position)
    print('\n--- STEP 3: Hit back button (save position) ---');
    
    final backButton = find.byIcon(Icons.arrow_back);
    await tester.tap(backButton.first);
    await tester.pumpAndSettle();
    print('✅ Returned to library (position saved)');

    // Verify progress was saved to database
    print('\n--- STEP 3.5: Verify progress saved to database ---');
    final verifyDb = AppDatabase();
    try {
      final progress = await verifyDb.getProgress(importedBookId);
      if (progress != null) {
        print('📊 Database progress: chapter=${progress.chapterIndex}, word=${progress.wordIndex}');
        expect(progress.wordIndex, equals(advancedWordIndex),
          reason: 'Progress should be saved with word index $advancedWordIndex but got ${progress.wordIndex}');
        print('✅ Progress correctly saved to database');
      } else {
        print('❌ No progress found in database!');
        fail('Progress was not saved to database');
      }
    } finally {
      await verifyDb.closeDatabase();
    }

    // Step 4: Reopen book and verify it resumes at exact word position
    print('\n--- STEP 4: Reopen book and verify resume ---');
    
    await tester.tap(find.text('Alice in Wonderland').first);
    await tester.pumpAndSettle();
    await tester.pump(Duration(seconds: 2));
    
    // Should go directly to reader (not show cover art again)
    final startReadingButtonAgain = find.text('Start Reading');
    expect(startReadingButtonAgain, findsNothing);
    print('✅ Book resumed directly to reader (no cover art page)');

    // Verify word index matches what we saved by reading from state
    final resumedState = container.read(epubReaderControllerProvider);
    final resumedWordIndex = resumedState.currentWordIndex;
    final resumedChapterIndex = resumedState.currentChapterIndex;
    print('📖 Resumed state: chapter=$resumedChapterIndex, word=$resumedWordIndex');
    
    // ASSERT that the word index matches exactly
    expect(resumedWordIndex, equals(advancedWordIndex), 
      reason: 'Book should resume at exact word position ($advancedWordIndex) but got $resumedWordIndex');
    expect(resumedChapterIndex, equals(advancedChapterIndex),
      reason: 'Book should resume at exact chapter position ($advancedChapterIndex) but got $resumedChapterIndex');
    
    print('✅ Book resumed at EXACT word position ($resumedWordIndex == $advancedWordIndex)');
    print('✅ Book resumed at EXACT chapter position ($resumedChapterIndex == $advancedChapterIndex)');

    await realDb.closeDatabase();

    print('\n=== WORD-LEVEL RESUME VERIFICATION WITH STATE ASSERTIONS PASSED ===');
  });
}