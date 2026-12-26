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
import 'package:rsvp_reader/features/reader/application/epub_reader_controller.dart';

// ignore_for_file: avoid_print

/// UI automation test that proves the play button resumes from saved position.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Play button resumes from saved word position (not restart)', (WidgetTester tester) async {
    final docsDir = await getApplicationDocumentsDirectory();
    final epubsDir = Directory('${docsDir.path}/epubs');
    String? coverImagePath;
    Uint8List? coverImageBytes;

    print('\n=== PLAY BUTTON RESUME UI AUTOMATION TEST ===');

    // Step 1: Import a book
    print('\n--- STEP 1: Import book ---');
    
    final assetData = await rootBundle.load(
      'test/fixtures/epubs/alice_in_wonderland.epub',
    );
    final epubBytes = assetData.buffer.asUint8List();

    final db = AppDatabase();
    int? importedBookId;
    
    try {
      if (!epubsDir.existsSync()) {
        epubsDir.createSync(recursive: true);
      }
      
      final storageKey = 'play_button_resume_test_${DateTime.now().millisecondsSinceEpoch}.epub';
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

    // Step 2: Open book and advance to a specific word
    print('\n--- STEP 2: Open book and advance to word 50 ---');
    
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
    
    // Record initial word index
    final initialState = container.read(epubReaderControllerProvider);
    final initialWordIndex = initialState.currentWordIndex;
    print('📖 Initial state: chapter=${initialState.currentChapterIndex}, word=$initialWordIndex');

    // Advance to word 50
    final controller = container.read(epubReaderControllerProvider.notifier);
    controller.skipForward(words: 50);
    await tester.pumpAndSettle();
    
    final advancedState = container.read(epubReaderControllerProvider);
    final advancedWordIndex = advancedState.currentWordIndex;
    print('📖 Advanced state: chapter=${advancedState.currentChapterIndex}, word=$advancedWordIndex');
    
    expect(advancedWordIndex, equals(50));
    print('✅ Advanced to word 50');

    // Step 3: Hit back button to save progress
    print('\n--- STEP 3: Hit back button (save position) ---');
    
    final backButton = find.byIcon(Icons.arrow_back);
    await tester.tap(backButton.first);
    await tester.pumpAndSettle();
    print('✅ Returned to library (position saved at word $advancedWordIndex)');

    // Step 4: Verify progress was saved to database
    print('\n--- STEP 4: Verify progress saved to database ---');
    final verifyDb = AppDatabase();
    try {
      final progress = await verifyDb.getProgress(importedBookId);
      if (progress != null) {
        print('📊 Database progress: chapter=${progress.chapterIndex}, word=${progress.wordIndex}');
        expect(progress.wordIndex, equals(50));
        print('✅ Progress correctly saved to database at word 50');
      } else {
        fail('Progress was not saved to database');
      }
    } finally {
      await verifyDb.closeDatabase();
    }

    // Step 5: Reopen book and verify it resumes at word 50
    print('\n--- STEP 5: Reopen book and verify resume ---');
    
    await tester.tap(find.text('Alice in Wonderland').first);
    await tester.pumpAndSettle();
    await tester.pump(Duration(seconds: 2));
    
    // Should go directly to reader (not show cover art again)
    final startReadingButtonAgain = find.text('Start Reading');
    expect(startReadingButtonAgain, findsNothing);
    print('✅ Book resumed directly to reader (no cover art page)');

    // Verify word index is 50 (resumed position)
    final resumedState = container.read(epubReaderControllerProvider);
    final resumedWordIndex = resumedState.currentWordIndex;
    print('📖 Resumed state: chapter=${resumedState.currentChapterIndex}, word=$resumedWordIndex');
    
    expect(resumedWordIndex, equals(50),
      reason: 'Book should resume at word 50 but got $resumedWordIndex');
    
    print('✅ Book resumed at EXACT word position (50 == 50)');

    // Step 6: Hit PLAY BUTTON and verify it continues from word 50 (not restart)
    print('\n--- STEP 6: Hit PLAY BUTTON and verify resume ---');
    
    // Find the play button (Icons.play_arrow or similar)
    final playButton = find.byIcon(Icons.play_arrow);
    expect(playButton, findsOneWidget);
    print('✅ Play button found');
    
    // Record word index before pressing play
    final beforePlayState = container.read(epubReaderControllerProvider);
    final beforePlayWordIndex = beforePlayState.currentWordIndex;
    print('📖 Word index before play: $beforePlayWordIndex');
    
    // Press the play button
    await tester.tap(playButton);
    await tester.pumpAndSettle();
    await tester.pump(Duration(milliseconds: 500)); // Wait a bit for words to advance
    
    // Record word index after pressing play
    final afterPlayState = container.read(epubReaderControllerProvider);
    final afterPlayWordIndex = afterPlayState.currentWordIndex;
    print('📖 Word index after play: $afterPlayWordIndex');
    
    // CRITICAL ASSERTION: The word index should be >= 50 (not reset to 0)
    expect(afterPlayWordIndex, greaterThanOrEqualTo(50),
      reason: 'Play button should resume from word 50, but got $afterPlayWordIndex (should be >= 50, not 0)');
    
    print('✅ Play button resumed from word $beforePlayWordIndex (did NOT restart at 0)');
    print('✅ Word advanced to $afterPlayWordIndex after pressing play');

    await realDb.closeDatabase();

    print('\n=== PLAY BUTTON RESUME UI AUTOMATION TEST PASSED ===');
  });
}