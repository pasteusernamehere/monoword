import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path_provider/path_provider.dart';

import 'package:rsvp_reader/core/storage/database.dart';
import 'package:rsvp_reader/features/epub_import/application/epub_parser_service.dart';

/// Test that validates actual reading behavior with real EPUB content.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;
  late Directory storageDir;

  setUpAll(() async {
    final docsDir = await getApplicationDocumentsDirectory();
    storageDir = Directory('${docsDir.path}/epubs');
    if (!storageDir.existsSync()) {
      storageDir.createSync(recursive: true);
    }

    db = AppDatabase();
    
    // Clean up any existing data
    await db.delete(db.books).go();
    await db.delete(db.readingProgress).go();
  });

  tearDownAll(() async {
    await db.closeDatabase();
  });

  test('EPUB parsing and text extraction works correctly', () async {
    // Load the Alice in Wonderland fixture
    final assetData = await rootBundle.load(
      'test/fixtures/epubs/alice_in_wonderland.epub',
    );
    final bytes = assetData.buffer.asUint8List();

    final parser = EpubParserService();
    final book = await parser.parse(bytes);

    // Verify basic structure
    expect(book.title, isNotEmpty);
    expect(book.chapters, isNotEmpty);
    
    // ignore: avoid_print
    // ignore: avoid_print
    // ignore: avoid_print
    print('Book title: ${book.title}');
    // ignore: avoid_print
    // ignore: avoid_print
    // ignore: avoid_print
    print('Number of chapters: ${book.chapters.length}');

    // Test first few chapters
    for (int i = 0; i < book.chapters.length && i < 3; i++) {
      final chapter = book.chapters[i];
      // ignore: avoid_print
    // ignore: avoid_print
    // ignore: avoid_print
      print('\n--- Chapter $i ---');
      // ignore: avoid_print
    // ignore: avoid_print
    // ignore: avoid_print
      print('Title: ${chapter.title}');
      // ignore: avoid_print
    // ignore: avoid_print
    // ignore: avoid_print
      print('Content file: ${chapter.contentFileName}');
      
      // Load the actual content
      final htmlContent = await parser.loadChapterContent(
        bytes,
        chapter.contentFileName,
      );
      
      expect(htmlContent, isNotNull);
      expect(htmlContent, isNotEmpty);
      
      // ignore: avoid_print
    // ignore: avoid_print
    // ignore: avoid_print
      print('HTML length: ${htmlContent!.length}');
      // ignore: avoid_print
    // ignore: avoid_print
    // ignore: avoid_print
      print('First 200 chars: ${htmlContent.substring(0, min(200, htmlContent.length))}');
      
      // Convert to text (simulating what the reader does)
      final text = _htmlToText(htmlContent);
      // ignore: avoid_print
    // ignore: avoid_print
    // ignore: avoid_print
      print('Text length: ${text.length}');
      // ignore: avoid_print
    // ignore: avoid_print
    // ignore: avoid_print
      print('First 200 chars of text: ${text.substring(0, min(200, text.length))}');
      
      // Verify text has proper casing and formatting
      expect(text, isNotEmpty);
      expect(text.contains(RegExp(r'[A-Z]')), isTrue, 
        reason: 'Text should contain uppercase letters');
    }
  });

  test('Word tokenization preserves correct casing', () async {
    final assetData = await rootBundle.load(
      'test/fixtures/epubs/alice_in_wonderland.epub',
    );
    final bytes = assetData.buffer.asUint8List();

    final parser = EpubParserService();
    final book = await parser.parse(bytes);

    // Get first chapter content
    final chapter = book.chapters.first;
    final htmlContent = await parser.loadChapterContent(
      bytes,
      chapter.contentFileName,
    );
    
    final text = _htmlToText(htmlContent!);
    
    // Tokenize using the same method as the reader
    // (This is a simplified version - in reality we'd use WordTokenizer)
    final words = text.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    
    // ignore: avoid_print
    // ignore: avoid_print
    // ignore: avoid_print
    print('\nFirst 20 tokenized words:');
    for (int i = 0; i < min(20, words.length); i++) {
      // ignore: avoid_print
    // ignore: avoid_print
    // ignore: avoid_print
      print('  [$i]: "${words[i]}"');
    }
    
    // Verify words have proper casing
    expect(words, isNotEmpty);
    
    // Check that we have a mix of cases (not all lowercase or all uppercase)
    final hasUppercase = words.any((w) => w.contains(RegExp(r'[A-Z]')));
    final hasLowercase = words.any((w) => w.contains(RegExp(r'[a-z]')));
    
    expect(hasUppercase, isTrue, reason: 'Should have words with uppercase letters');
    expect(hasLowercase, isTrue, reason: 'Should have words with lowercase letters');
  });

  test('Multiple chapters can be loaded and read', () async {
    final assetData = await rootBundle.load(
      'test/fixtures/epubs/alice_in_wonderland.epub',
    );
    final bytes = assetData.buffer.asUint8List();

    final parser = EpubParserService();
    final book = await parser.parse(bytes);

    // ignore: avoid_print
    // ignore: avoid_print
    // ignore: avoid_print
    print('\nTesting ${book.chapters.length} chapters...');
    
    int chaptersWithContent = 0;
    int totalWords = 0;
    
    for (int i = 0; i < book.chapters.length; i++) {
      final chapter = book.chapters[i];
      
      final htmlContent = await parser.loadChapterContent(
        bytes,
        chapter.contentFileName,
      );
      
      if (htmlContent != null && htmlContent.isNotEmpty) {
        final text = _htmlToText(htmlContent);
        final words = text.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
        
        chaptersWithContent++;
        totalWords += words.length;
        
        if (i < 5) { // Print details for first 5 chapters
    // ignore: avoid_print
    // ignore: avoid_print
          print('Chapter $i (${chapter.title}): ${words.length} words');
    // ignore: avoid_print
    // ignore: avoid_print
          print('  First word: "${words.first}"');
    // ignore: avoid_print
    // ignore: avoid_print
          print('  Last word: "${words.last}"');
        }
      }
    }
    
    // ignore: avoid_print
    // ignore: avoid_print
    // ignore: avoid_print
    print('\nSummary:');
    // ignore: avoid_print
    // ignore: avoid_print
    // ignore: avoid_print
    print('  Chapters with content: $chaptersWithContent/${book.chapters.length}');
    // ignore: avoid_print
    // ignore: avoid_print
    // ignore: avoid_print
    print('  Total words: $totalWords');
    // ignore: avoid_print
    // ignore: avoid_print
    // ignore: avoid_print
    print('  Average words per chapter: ${totalWords / chaptersWithContent}');
    
    expect(chaptersWithContent, greaterThan(0));
    expect(totalWords, greaterThan(1000), reason: 'Should have substantial content');
  });
}

/// Convert HTML to plain text (matching the reader's implementation).
String _htmlToText(String html) {
  if (html.isEmpty) return '';

  String text = html;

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