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
import 'package:rsvp_reader/app/router.dart';
import 'package:rsvp_reader/features/reader/application/epub_reader_controller.dart';

// ignore_for_file: avoid_print

/// Test that captures screenshots and asserts chapter index changes.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Chapter navigation: assert state changes with screenshots', 
      (WidgetTester tester) async {
    final docsDir = await getApplicationDocumentsDirectory();
    final epubsDir = Directory('${docsDir.path}/epubs');

    print('\n=== CHAPTER NAVIGATION WITH STATE ASSERTIONS ===');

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
      
      final storageKey = 'state_assertion_test_${DateTime.now().millisecondsSinceEpoch}.epub';
      final epubFile = File('${epubsDir.path}/$storageKey');
      await epubFile.writeAsBytes(epubBytes);
      
      final bookId = await db.insertBook(
        BooksCompanion.insert(
          title: 'Alice in Wonderland',
          author: const Value('Lewis Carroll'),
          storageKey: storageKey,
        ),
      );
      print('✅ Book imported with ID: $bookId');
      
    } finally {
      await db.closeDatabase();
    }

    // Step 2: Open reader and capture initial state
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

    // Get the container to access provider state
    final element = tester.element(find.byType(Scaffold));
    final container = ProviderScope.containerOf(element);

    // Step 3: Verify initial chapter index
    print('\n--- STEP 3: Check initial chapter index ---');
    
    final readerController = container.read(epubReaderControllerProvider.notifier);
    final initialState = container.read(epubReaderControllerProvider);
    
    print('Initial chapter index: ${initialState.currentChapterIndex}');
    print('Initial word index: ${initialState.currentWordIndex}');
    print('Book loaded: ${initialState.book != null}');
    print('Chapters available: ${initialState.book?.chapters.length ?? 0}');
    
    expect(initialState.book, isNotNull);
    expect(initialState.book!.chapters.length, greaterThan(1));
    
    final initialChapterIndex = initialState.currentChapterIndex;
    final initialWordText = initialState.tokenizedWords.isNotEmpty 
        ? initialState.tokenizedWords[initialState.currentWordIndex].text 
        : '';
    
    print('Initial word: "$initialWordText"');

    // Step 4: Tap next chapter and verify state changed
    print('\n--- STEP 4: Test next chapter ---');
    
    final nextButton = find.byIcon(Icons.skip_next);
    expect(nextButton, findsOneWidget);
    
    await tester.tap(nextButton);
    await tester.pumpAndSettle();
    await tester.pump(Duration(seconds: 1));
    
    final afterNextState = container.read(epubReaderControllerProvider);
    print('After next - chapter index: ${afterNextState.currentChapterIndex}');
    print('After next - word index: ${afterNextState.currentWordIndex}');
    
    final afterNextWordText = afterNextState.tokenizedWords.isNotEmpty 
        ? afterNextState.tokenizedWords[afterNextState.currentWordIndex].text 
        : '';
    print('After next - word: "$afterNextWordText"');
    
    // Verify chapter index changed
    expect(afterNextState.currentChapterIndex, greaterThan(initialChapterIndex));
    print('✅ Chapter index changed from $initialChapterIndex to ${afterNextState.currentChapterIndex}');
    
    // Verify word content changed (or at least the state updated)
    if (afterNextWordText.isNotEmpty && initialWordText.isNotEmpty) {
      expect(afterNextWordText, isNot(equals(initialWordText)));
      print('✅ Word content changed from "$initialWordText" to "$afterNextWordText"');
    }

    // Step 5: Tap previous chapter and verify state changed back
    print('\n--- STEP 5: Test previous chapter ---');
    
    final prevButton = find.byIcon(Icons.skip_previous);
    expect(prevButton, findsOneWidget);
    
    await tester.tap(prevButton);
    await tester.pumpAndSettle();
    await tester.pump(Duration(seconds: 1));
    
    final afterPrevState = container.read(epubReaderControllerProvider);
    print('After prev - chapter index: ${afterPrevState.currentChapterIndex}');
    print('After prev - word index: ${afterPrevState.currentWordIndex}');
    
    // Verify chapter index changed back
    expect(afterPrevState.currentChapterIndex, lessThan(afterNextState.currentChapterIndex));
    print('✅ Chapter index changed from ${afterNextState.currentChapterIndex} to ${afterPrevState.currentChapterIndex}');

    // Step 6: Test multiple navigations
    print('\n--- STEP 6: Test multiple chapter navigations ---');
    
    int previousChapterIndex = afterPrevState.currentChapterIndex;
    
    for (int i = 0; i < 3; i++) {
      await tester.tap(nextButton);
      await tester.pumpAndSettle();
      await tester.pump(Duration(milliseconds: 500));
      
      final state = container.read(epubReaderControllerProvider);
      print('Navigation $i - chapter index: ${state.currentChapterIndex}');
      
      expect(state.currentChapterIndex, greaterThan(previousChapterIndex));
      previousChapterIndex = state.currentChapterIndex;
    }
    
    print('✅ Multiple chapter navigations work correctly');

    // Step 7: Verify back to library works
    print('\n--- STEP 7: Test back to library ---');
    
    final router = GoRouter.of(element);
    router.go('/');
    await tester.pumpAndSettle();
    
    expect(find.text('Library'), findsOneWidget);
    print('✅ Back to library works');

    await realDb.closeDatabase();

    print('\n=== CHAPTER NAVIGATION WITH STATE ASSERTIONS PASSED ===');
  });

  testWidgets('Verify "Bad state" error is fixed with multiple progress entries', 
      (WidgetTester tester) async {
    final docsDir = await getApplicationDocumentsDirectory();
    final epubsDir = Directory('${docsDir.path}/epubs');

    print('\n=== BAD STATE ERROR FIX VERIFICATION ===');

    // Import a book
    final assetData = await rootBundle.load(
      'test/fixtures/epubs/alice_in_wonderland.epub',
    );
    final epubBytes = assetData.buffer.asUint8List();

    final db = AppDatabase();
    
    try {
      if (!epubsDir.existsSync()) {
        epubsDir.createSync(recursive: true);
      }
      
      final storageKey = 'bad_state_fix_${DateTime.now().millisecondsSinceEpoch}.epub';
      final epubFile = File('${epubsDir.path}/$storageKey');
      await epubFile.writeAsBytes(epubBytes);
      
      final bookId = await db.insertBook(
        BooksCompanion.insert(
          title: 'Alice in Wonderland',
          author: const Value('Lewis Carroll'),
          storageKey: storageKey,
        ),
      );
      
      // Save multiple progress entries to simulate the bug condition
      for (int i = 0; i < 5; i++) {
        await db.saveProgress(
          ReadingProgressCompanion.insert(
            bookId: bookId,
            chapterIndex: Value(i),
            wordIndex: const Value(0),
            updatedAt: Value(DateTime.now()),
          ),
        );
      }
      
      print('✅ Saved 5 progress entries for same book');
      
      // Now try to load progress - this should NOT throw "Bad state: Too many elements"
      final progress = await db.getProgress(bookId);
      
      expect(progress, isNotNull);
      print('✅ getProgress() returned successfully without throwing');
      print('   Progress chapter index: ${progress!.chapterIndex}');
      
    } finally {
      await db.closeDatabase();
    }

    // Reopen database and verify it still works
    final reopenedDb = AppDatabase();
    try {
      final books = await reopenedDb.getAllBooks();
      expect(books.length, greaterThan(0));
      print('✅ Database reopened successfully');
      print('   Books in DB: ${books.length}');
      
      // Try to get progress again
      final bookId = books.first.id;
      final progress = await reopenedDb.getProgress(bookId);
      expect(progress, isNotNull);
      print('✅ getProgress() works after database reopen');
      
    } finally {
      await reopenedDb.closeDatabase();
    }

    print('\n=== BAD STATE ERROR FIX VERIFICATION PASSED ===');
  });
}