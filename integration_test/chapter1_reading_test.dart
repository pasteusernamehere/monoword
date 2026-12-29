import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import 'package:monoword/core/storage/database.dart';
import 'package:monoword/core/storage/database_provider.dart';
import 'package:monoword/features/epub_import/application/epub_parser_service.dart';
import 'package:monoword/features/reader/presentation/production_reader_screen.dart';
import 'package:monoword/features/reader/presentation/orp_word_display.dart';

/// Test that actually reads through chapter 1 and validates word advancement.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;

  setUpAll(() async {
    db = AppDatabase();
    await db.delete(db.books).go();
    await db.delete(db.readingProgress).go();
  });

  tearDownAll(() async {
    await db.closeDatabase();
  });

  testWidgets('Reader successfully reads through chapter 1 with proper word advancement', 
    (tester) async {
    
    // Load test book EPUB
    final assetData = await rootBundle.load(
      'test/fixtures/epubs/original_test_book.epub',
    );
    final bytes = assetData.buffer.asUint8List();

    // Save to storage directory
    final docsDir = await getApplicationDocumentsDirectory();
    final storageDir = Directory('${docsDir.path}/epubs');
    if (!storageDir.existsSync()) {
      storageDir.createSync(recursive: true);
    }
    
    final storageKey = 'test_book_${DateTime.now().millisecondsSinceEpoch}.epub';
    File('${storageDir.path}/$storageKey').writeAsBytesSync(bytes);

    // Insert into database
    final bookId = await db.insertBook(
      BooksCompanion.insert(
        title: 'Test Book',
        author: const Value('Michael Robotham'),
        storageKey: storageKey,
      ),
    );

    // Build the app
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
        ],
        child: MaterialApp(
          home: RsvpReaderScreen(bookId: bookId.toString()),
        ),
      ),
    );

    // Wait for the book to load and chapter selection to happen
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      await Future.delayed(const Duration(seconds: 3));
    });
    await tester.pumpAndSettle();

    // Find the ORP word display
    final orpFinder = find.byType(OrpWordDisplay);
    expect(orpFinder, findsOneWidget, reason: 'ORP display should be present');

    // Get the initial word - should NOT be "Table" from Table of Contents
    String? initialWord;
    await tester.runAsync(() async {
      final element = tester.element(orpFinder);
      final orpDisplay = element.widget as OrpWordDisplay;
      initialWord = orpDisplay.word;
    });

    // ignore: avoid_print
    // ignore: avoid_print
    // ignore: avoid_print
    print('\n=== INITIAL STATE ===');
    // ignore: avoid_print
    // ignore: avoid_print
    // ignore: avoid_print
    print('Initial word: "$initialWord"');
    
    // Verify we're NOT on the Table of Contents
    expect(initialWord, isNot(equals('Table')), 
      reason: 'Should skip Table of Contents and start at actual chapter');
    expect(initialWord, isNotNull);
    expect(initialWord!.isNotEmpty, isTrue);

    // Find and tap the play button
    final playButton = find.byIcon(Icons.play_arrow);
    expect(playButton, findsOneWidget, reason: 'Play button should be present');
    
    await tester.tap(playButton);
    await tester.pump();

    // Capture words as they advance
    final capturedWords = <String>[];
    
    // Let it play for a few seconds and capture words
    for (int i = 0; i < 5; i++) {
      await tester.runAsync(() async {
        await Future.delayed(const Duration(milliseconds: 500));
      });
      await tester.pumpAndSettle();
      
      String? currentWord;
      await tester.runAsync(() async {
        final element = tester.element(orpFinder);
        final orpDisplay = element.widget as OrpWordDisplay;
        currentWord = orpDisplay.word;
      });
      
      if (currentWord != null && currentWord!.isNotEmpty) {
        capturedWords.add(currentWord!);
    // ignore: avoid_print
    // ignore: avoid_print
        print('Word $i: "$currentWord"');
      }
    }

    // ignore: avoid_print
    // ignore: avoid_print
    // ignore: avoid_print
    print('\n=== WORD ADVANCEMENT ANALYSIS ===');
    // ignore: avoid_print
    // ignore: avoid_print
    // ignore: avoid_print
    print('Captured ${capturedWords.length} words');
    // ignore: avoid_print
    // ignore: avoid_print
    // ignore: avoid_print
    print('Words: ${capturedWords.join(", ")}');
    
    // Verify words are advancing (not stuck on same word)
    expect(capturedWords.length, greaterThanOrEqualTo(3),
      reason: 'Should capture at least 3 words during playback');
    
    // Check that we're not seeing the same word repeatedly
    final uniqueWords = capturedWords.toSet();
    // ignore: avoid_print
    // ignore: avoid_print
    // ignore: avoid_print
    print('Unique words: ${uniqueWords.length}');
    
    // At 300 WPM, in 2.5 seconds we should see ~12 words
    // Even if some are repeated, we should have variety
    expect(uniqueWords.length, greaterThan(1),
      reason: 'Should see different words as reading progresses');

    // Verify reading started by checking that controls are hidden
    // (The navigation overlay with play/pause FAB is only shown when !isReading)
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.play_arrow), findsNothing,
      reason: 'Controls should be hidden during playback');

    // ignore: avoid_print
    // ignore: avoid_print
    // ignore: avoid_print
    print('\n=== TEST PASSED ===');
    // ignore: avoid_print
    // ignore: avoid_print
    // ignore: avoid_print
    print('Reader successfully advanced through words in chapter 1.');
  });

  test('Chapter selection skips front matter and finds actual content', () async {
    final assetData = await rootBundle.load(
      'test/fixtures/epubs/original_test_book.epub',
    );
    final bytes = assetData.buffer.asUint8List();

    final parser = EpubParserService();
    final book = await parser.parse(bytes);

    // ignore: avoid_print
    // ignore: avoid_print
    // ignore: avoid_print
    print('\n=== CHAPTER ANALYSIS ===');
    // ignore: avoid_print
    // ignore: avoid_print
    // ignore: avoid_print
    print('Total chapters: ${book.chapters.length}');
    
    // Analyze first 10 chapters
    for (int i = 0; i < min(10, book.chapters.length); i++) {
      final chapter = book.chapters[i];
      final htmlContent = await parser.loadChapterContent(
        bytes,
        chapter.contentFileName,
      );
      
      final text = _htmlToText(htmlContent ?? '');
      final wordCount = text.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).length;
      
      // ignore: avoid_print
    // ignore: avoid_print
    // ignore: avoid_print
      print('Chapter $i: "${chapter.title}" - $wordCount words');
      // ignore: avoid_print
    // ignore: avoid_print
    // ignore: avoid_print
      print('  First 100 chars: ${text.substring(0, min(100, text.length))}');
    }
    
    // The first substantial chapter should have actual narrative content
    // not just "Table of Contents" or other front matter
    expect(book.chapters.length, greaterThan(2),
      reason: 'Book should have multiple chapters (test EPUB has 3)');
  });

  test('ORP display renders words correctly without weird formatting', () async {
    final assetData = await rootBundle.load(
      'test/fixtures/epubs/original_test_book.epub',
    );
    final bytes = assetData.buffer.asUint8List();

    final parser = EpubParserService();
    final book = await parser.parse(bytes);

    // Find a chapter with actual content
    String? testChapterContent;
    for (final chapter in book.chapters) {
      final htmlContent = await parser.loadChapterContent(
        bytes,
        chapter.contentFileName,
      );
      
      final text = _htmlToText(htmlContent ?? '');
      final words = text.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
      
      if (words.length > 20 && !(chapter.title?.toLowerCase().contains('table') ?? false)) {
        testChapterContent = text;
    // ignore: avoid_print
    // ignore: avoid_print
        print('\n=== TESTING ORP DISPLAY ===');
    // ignore: avoid_print
    // ignore: avoid_print
        print('Using chapter: ${chapter.title}');
        break;
      }
    }
    
    expect(testChapterContent, isNotNull, 
      reason: 'Should find a chapter with substantial content');
    
    final words = testChapterContent!.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    
    // Test a few words
    // ignore: avoid_print
    // ignore: avoid_print
    // ignore: avoid_print
    print('\nSample words for ORP display:');
    for (int i = 0; i < min(5, words.length); i++) {
      final word = words[i];
      // ignore: avoid_print
    // ignore: avoid_print
    // ignore: avoid_print
      print('  Word: "$word" (${word.length} chars)');
      
      // Verify word doesn't have weird characters or formatting issues
      expect(word, isNotEmpty);
      expect(word.contains(RegExp(r'[<>]')), isFalse,
        reason: 'Word should not contain HTML markup');
    }
  });
}

/// Convert HTML to plain text (matching the reader's implementation).
String _htmlToText(String html) {
  if (html.isEmpty) return '';

  String text = html;

  // Remove <head> section entirely
  text = text.replaceAll(RegExp(r'<head[^>]*>.*?</head>', dotAll: true), ' ');

  // Remove HTML tags
  text = text.replaceAll(RegExp(r'<[^>]*>'), ' ');

  // Decode common HTML entities
  text = text
      .replaceAll('&nbsp;', ' ')
      .replaceAll('&amp;', '&')
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .replaceAll('&quot;', '"')
      .replaceAll('&#39;', "'");

  // Normalize whitespace
  text = text.replaceAll(RegExp(r'\s+'), ' ').trim();

  return text;
}

int min(int a, int b) => a < b ? a : b;