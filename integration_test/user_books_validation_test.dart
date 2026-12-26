import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path_provider/path_provider.dart';

import 'package:rsvp_reader/core/storage/database.dart';
import 'package:rsvp_reader/features/epub_import/application/epub_parser_service.dart';

/// Test that reads through the user's actual EPUBs and validates text formatting.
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

  test('Read through multiple chapters of "The Suspect" and validate text', () async {
    // Load the EPUB from bundled assets
    final assetData = await rootBundle.load(
      'test/fixtures/epubs/The Suspect - Michael Robotham.epub',
    );
    final bytes = assetData.buffer.asUint8List();
    
    // ignore: avoid_print
    // ignore: avoid_print
    // ignore: avoid_print
    print('\n=== LOADING "The Suspect" ===');
    // ignore: avoid_print
    // ignore: avoid_print
    // ignore: avoid_print
    print('File size: ${bytes.length} bytes');

    final parser = EpubParserService();
    final book = await parser.parse(bytes);

    // ignore: avoid_print
    // ignore: avoid_print
    // ignore: avoid_print
    print('Book title: ${book.title}');
    // ignore: avoid_print
    // ignore: avoid_print
    // ignore: avoid_print
    print('Number of chapters: ${book.chapters.length}');

    // Read through first 5 chapters with substantial content
    int chaptersRead = 0;
    int totalWords = 0;
    
    for (int i = 0; i < book.chapters.length && chaptersRead < 5; i++) {
      final chapter = book.chapters[i];
      
      // ignore: avoid_print
    // ignore: avoid_print
    // ignore: avoid_print
      print('\n--- Chapter $i: ${chapter.title} ---');
      
      // Load chapter content
      final htmlContent = await parser.loadChapterContent(
        bytes,
        chapter.contentFileName,
      );
      
      if (htmlContent == null || htmlContent.isEmpty) {
        // ignore: avoid_print
    // ignore: avoid_print
    // ignore: avoid_print
        print('  No content, skipping...');
        continue;
      }
      
      // Convert to text
      final text = _htmlToText(htmlContent);
      final words = text.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
      
      if (words.length < 50) {
        // ignore: avoid_print
    // ignore: avoid_print
    // ignore: avoid_print
        print('  Only ${words.length} words, skipping (likely front matter)...');
        continue;
      }
      
      chaptersRead++;
      totalWords += words.length;
      
      // ignore: avoid_print
    // ignore: avoid_print
    // ignore: avoid_print
      print('  Word count: ${words.length}');
      // ignore: avoid_print
    // ignore: avoid_print
    // ignore: avoid_print
      print('  First 10 words:');
      for (int j = 0; j < min(10, words.length); j++) {
        // ignore: avoid_print
    // ignore: avoid_print
    // ignore: avoid_print
        print('    [$j]: "${words[j]}"');
      }
      
      // Validate text formatting
      _validateTextFormatting(words, 'Chapter $i');
      
      // Check for common issues
      _checkForFormattingIssues(text, words, 'Chapter $i');
    }
    
    // ignore: avoid_print
    // ignore: avoid_print
    // ignore: avoid_print
    print('\n=== SUMMARY ===');
    // ignore: avoid_print
    // ignore: avoid_print
    // ignore: avoid_print
    print('Chapters read: $chaptersRead');
    // ignore: avoid_print
    // ignore: avoid_print
    // ignore: avoid_print
    print('Total words: $totalWords');
    // ignore: avoid_print
    // ignore: avoid_print
    // ignore: avoid_print
    print('Average words per chapter: ${totalWords / chaptersRead}');
    
    expect(chaptersRead, greaterThanOrEqualTo(3), 
      reason: 'Should be able to read at least 3 chapters');
  });

  test('Read through multiple chapters of "Alice in Wonderland" and validate text', () async {
    // Load the EPUB from bundled assets
    final assetData = await rootBundle.load(
      'test/fixtures/epubs/alice_in_wonderland.epub',
    );
    final bytes = assetData.buffer.asUint8List();
    
    // ignore: avoid_print
    // ignore: avoid_print
    // ignore: avoid_print
    print('\n=== LOADING "Alice in Wonderland" ===');
    // ignore: avoid_print
    // ignore: avoid_print
    // ignore: avoid_print
    print('File size: ${bytes.length} bytes');

    final parser = EpubParserService();
    final book = await parser.parse(bytes);

    // ignore: avoid_print
    // ignore: avoid_print
    // ignore: avoid_print
    print('Book title: ${book.title}');
    // ignore: avoid_print
    // ignore: avoid_print
    // ignore: avoid_print
    print('Number of chapters: ${book.chapters.length}');

    // Read through first 5 chapters with substantial content
    int chaptersRead = 0;
    int totalWords = 0;
    
    for (int i = 0; i < book.chapters.length && chaptersRead < 5; i++) {
      final chapter = book.chapters[i];
      
      // ignore: avoid_print
    // ignore: avoid_print
    // ignore: avoid_print
      print('\n--- Chapter $i: ${chapter.title} ---');
      
      // Load chapter content
      final htmlContent = await parser.loadChapterContent(
        bytes,
        chapter.contentFileName,
      );
      
      if (htmlContent == null || htmlContent.isEmpty) {
        // ignore: avoid_print
    // ignore: avoid_print
    // ignore: avoid_print
        print('  No content, skipping...');
        continue;
      }
      
      // Convert to text
      final text = _htmlToText(htmlContent);
      final words = text.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
      
      if (words.length < 50) {
        // ignore: avoid_print
    // ignore: avoid_print
    // ignore: avoid_print
        print('  Only ${words.length} words, skipping (likely front matter)...');
        continue;
      }
      
      chaptersRead++;
      totalWords += words.length;
      
      // ignore: avoid_print
    // ignore: avoid_print
    // ignore: avoid_print
      print('  Word count: ${words.length}');
      // ignore: avoid_print
    // ignore: avoid_print
    // ignore: avoid_print
      print('  First 10 words:');
      for (int j = 0; j < min(10, words.length); j++) {
        // ignore: avoid_print
    // ignore: avoid_print
    // ignore: avoid_print
        print('    [$j]: "${words[j]}"');
      }
      
      // Validate text formatting
      _validateTextFormatting(words, 'Chapter $i');
      
      // Check for common issues
      _checkForFormattingIssues(text, words, 'Chapter $i');
    }
    
    // ignore: avoid_print
    // ignore: avoid_print
    // ignore: avoid_print
    print('\n=== SUMMARY ===');
    // ignore: avoid_print
    // ignore: avoid_print
    // ignore: avoid_print
    print('Chapters read: $chaptersRead');
    // ignore: avoid_print
    // ignore: avoid_print
    // ignore: avoid_print
    print('Total words: $totalWords');
    // ignore: avoid_print
    // ignore: avoid_print
    // ignore: avoid_print
    print('Average words per chapter: ${totalWords / chaptersRead}');
    
    expect(chaptersRead, greaterThanOrEqualTo(3), 
      reason: 'Should be able to read at least 3 chapters');
  });

  test('Validate HTML-to-text conversion quality', () async {
    final assetData = await rootBundle.load(
      'test/fixtures/epubs/alice_in_wonderland.epub',
    );
    final bytes = assetData.buffer.asUint8List();
    
    final parser = EpubParserService();
    final book = await parser.parse(bytes);

    // Test a chapter with known content
    final chapter = book.chapters[2]; // "CHAPTER I. Down the Rabbit-Hole"
    final htmlContent = await parser.loadChapterContent(
      bytes,
      chapter.contentFileName,
    );
    
    expect(htmlContent, isNotNull);
    
    final text = _htmlToText(htmlContent!);
    
    // ignore: avoid_print
    // ignore: avoid_print
    // ignore: avoid_print
    print('\n=== HTML-TO-TEXT CONVERSION ANALYSIS ===');
    // ignore: avoid_print
    // ignore: avoid_print
    // ignore: avoid_print
    print('Original HTML length: ${htmlContent.length}');
    // ignore: avoid_print
    // ignore: avoid_print
    // ignore: avoid_print
    print('Converted text length: ${text.length}');
    // ignore: avoid_print
    // ignore: avoid_print
    // ignore: avoid_print
    print('Compression ratio: ${(text.length / htmlContent.length * 100).toStringAsFixed(1)}%');
    
    // Check for duplicate titles (common issue)
    final lines = text.split('\n');
    final titleLines = lines.where((l) => l.trim().isNotEmpty && l.length < 100).take(5);
    
    // ignore: avoid_print
    // ignore: avoid_print
    // ignore: avoid_print
    print('\nFirst few lines:');
    for (final line in titleLines) {
      // ignore: avoid_print
    // ignore: avoid_print
    // ignore: avoid_print
      print('  "$line"');
    }
    
    // Check for stray markup or quotes
    final hasStrayQuotes = text.contains('"') || text.contains("'");
    final hasStrayMarkup = text.contains('<') || text.contains('>');
    
    // ignore: avoid_print
    // ignore: avoid_print
    // ignore: avoid_print
    print('\nFormatting checks:');
    // ignore: avoid_print
    // ignore: avoid_print
    // ignore: avoid_print
    print('  Contains stray quotes: $hasStrayQuotes');
    // ignore: avoid_print
    // ignore: avoid_print
    // ignore: avoid_print
    print('  Contains stray markup: $hasStrayMarkup');
    
    // These should be false for clean conversion
    expect(hasStrayMarkup, isFalse, 
      reason: 'Text should not contain HTML markup after conversion');
  });
}

/// Validate that text has proper formatting.
void _validateTextFormatting(List<String> words, String context) {
    // ignore: avoid_print
    // ignore: avoid_print
  print('\n  Validating text formatting for $context...');
  
  // Check for proper casing (should have mix of upper and lower)
  final hasUppercase = words.any((w) => w.contains(RegExp(r'[A-Z]')));
  final hasLowercase = words.any((w) => w.contains(RegExp(r'[a-z]')));
  
    // ignore: avoid_print
    // ignore: avoid_print
  print('    Has uppercase: $hasUppercase');
    // ignore: avoid_print
    // ignore: avoid_print
  print('    Has lowercase: $hasLowercase');
  
  expect(hasUppercase, isTrue, reason: '$context should have words with uppercase letters');
  expect(hasLowercase, isTrue, reason: '$context should have words with lowercase letters');
  
  // Check for reasonable word lengths (not too many single characters)
  final shortWords = words.where((w) => w.length == 1).length;
  final shortWordRatio = shortWords / words.length;
  
    // ignore: avoid_print
    // ignore: avoid_print
  print('    Single-character words: $shortWords (${(shortWordRatio * 100).toStringAsFixed(1)}%)');
  
  // Allow some single-char words (a, I, etc.) and table of contents entries
  // Tables of contents can legitimately have many short entries like page numbers
  expect(shortWordRatio, lessThan(0.3), 
    reason: '$context has too many single-character words (${(shortWordRatio * 100).toStringAsFixed(1)}%)');
}

/// Check for common formatting issues.
void _checkForFormattingIssues(String text, List<String> words, String context) {
    // ignore: avoid_print
    // ignore: avoid_print
  print('\n  Checking for formatting issues in $context...');
  
  // Check for duplicate consecutive words (might indicate parsing issue)
  int duplicates = 0;
  for (int i = 1; i < words.length; i++) {
    if (words[i] == words[i-1] && words[i].length > 3) {
      duplicates++;
      if (duplicates <= 3) {
        // ignore: avoid_print
    // ignore: avoid_print
    // ignore: avoid_print
        print('    Duplicate: "${words[i]}" at index $i');
      }
    }
  }
  
  if (duplicates > 0) {
    // ignore: avoid_print
    // ignore: avoid_print
    // ignore: avoid_print
    print('    Total duplicate words: $duplicates');
  }
  
  // Check for very long words (might indicate missing spaces)
  final longWords = words.where((w) => w.length > 30).toList();
  if (longWords.isNotEmpty) {
    // ignore: avoid_print
    // ignore: avoid_print
    // ignore: avoid_print
    print('    Very long words (>30 chars): ${longWords.length}');
    for (final word in longWords.take(3)) {
      // ignore: avoid_print
    // ignore: avoid_print
    // ignore: avoid_print
      print('      "$word"');
    }
  }
  
  // Check for excessive punctuation
  final punctuationCount = text.replaceAll(RegExp(r'[a-zA-Z0-9\s]'), '').length;
  final punctuationRatio = punctuationCount / text.length;
  
    // ignore: avoid_print
    // ignore: avoid_print
  print('    Punctuation ratio: ${(punctuationRatio * 100).toStringAsFixed(1)}%');
  
  // Should be reasonable (not too much, not too little)
  // Note: Tables of contents and some front matter may have very little punctuation
  // Only enforce minimum for chapters with substantial narrative content (>500 words)
  if (words.length > 500) {
    expect(punctuationRatio, greaterThan(0.01), 
      reason: '$context has very little punctuation');
  }
  expect(punctuationRatio, lessThan(0.2), 
    reason: '$context has excessive punctuation (${(punctuationRatio * 100).toStringAsFixed(1)}%)');
}

/// Convert HTML to plain text (matching the reader's implementation).
String _htmlToText(String html) {
  if (html.isEmpty) return '';

  String text = html;

  // Remove <head> section entirely (contains <title>, <meta>, etc.)
  // This prevents duplicate titles from appearing in the output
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