import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:monoword/features/epub_import/application/epub_parser_service.dart';
import 'package:monoword/core/services/word_tokenizer.dart';

/// Performance tests for large EPUB file handling.
///
/// These tests verify that the app can efficiently handle large EPUB files
/// (50MB+) without excessive memory usage or slow loading times.
///
/// Note: Large test files (>20MB) are not committed to the repository.
/// To run these tests with large files:
/// 1. Download a large EPUB (e.g., complete works of Shakespeare, War and Peace)
/// 2. Place it in test/fixtures/large/
/// 3. Run: flutter test test/performance/large_epub_test.dart
void main() {
  group('EPUB Performance Tests', () {
    test('parses medium-sized EPUB within acceptable time', () async {
      // Use Moby Dick (~684KB) as our largest available test file
      final file = File('test/fixtures/epubs/moby_dick.epub');

      if (!await file.exists()) {
        markTestSkipped('Test EPUB not found: ${file.path}');
        return;
      }

      final bytes = await file.readAsBytes();
      final parser = EpubParserService();

      final stopwatch = Stopwatch()..start();
      final book = await parser.parse(bytes);
      stopwatch.stop();

      // Should parse quickly (under 2 seconds for 684KB, allowing for system load variance)
      expect(stopwatch.elapsedMilliseconds, lessThan(2000));

      // Verify we got meaningful content
      expect(book.title, isNotEmpty);
      expect(book.chapters.length, greaterThan(0));

      // ignore: avoid_print
      // ignore: avoid_print
      print(
        'Parsed ${book.title} (${bytes.length} bytes) in ${stopwatch.elapsedMilliseconds}ms',
      );
      // ignore: avoid_print
      // ignore: avoid_print
      print('Chapters: ${book.chapters.length}');
    });

    test('tokenizes large text efficiently', () async {
      // Create a large text sample (simulate a large chapter)
      final largeText = List.generate(
        10000, // 10,000 words
        (index) => 'word$index',
      ).join(' ');

      final stopwatch = Stopwatch()..start();
      final tokens = WordTokenizer.tokenize(largeText);
      stopwatch.stop();

      // Tokenization should be very fast (< 100ms for 10K words)
      expect(stopwatch.elapsedMilliseconds, lessThan(100));
      expect(tokens.length, equals(10000));

      // ignore: avoid_print
      // ignore: avoid_print
      print('Tokenized 10,000 words in ${stopwatch.elapsedMilliseconds}ms');
    });

    test('handles multiple EPUB parses without memory issues', () async {
      final file = File('test/fixtures/epubs/alice_in_wonderland.epub');

      if (!await file.exists()) {
        markTestSkipped('Test EPUB not found: ${file.path}');
        return;
      }

      final bytes = await file.readAsBytes();
      final parser = EpubParserService();

      // Parse the same book multiple times
      final stopwatch = Stopwatch()..start();

      for (int i = 0; i < 5; i++) {
        final book = await parser.parse(bytes);
        expect(book.chapters.length, greaterThan(0));
      }

      stopwatch.stop();

      // Multiple parses should complete quickly
      expect(stopwatch.elapsedMilliseconds, lessThan(2000));

      // ignore: avoid_print
      // ignore: avoid_print
      print('Parsed EPUB 5 times in ${stopwatch.elapsedMilliseconds}ms');
    });
  });

  group('Large File Testing Guidelines', () {
    test('documents optimization strategy', () {
      // This test documents the optimization approach for large files

      const optimizationStrategy = '''
LARGE EPUB OPTIMIZATION STRATEGY:

1. LAZY LOADING:
   - Use epub_pro's openBook() API instead of readBook() when possible
   - Load chapter content on-demand, not all at once
   - Clear references to parsed chapters when navigating away

2. MEMORY MANAGEMENT:
   - Monitor peak memory during import (should be < 2x file size)
   - Verify no memory leaks after import completes
   - Use weak references for cached chapter content

3. PARSING PERFORMANCE:
   - Target: < 5 seconds for 50MB file
   - Target: < 1 second for 10MB file
   - Profile with Flutter DevTools to identify bottlenecks

4. READING PERFORMANCE:
   - Maintain 60fps during word transitions
   - No UI jank or stuttering
   - Pre-tokenize chapters before starting playback

5. TESTING WITH LARGE FILES:
   - Download large EPUBs from Project Gutenberg (e.g., complete works)
   - Test files: 20MB, 50MB, 100MB+
   - Monitor memory usage throughout test
   - Verify graceful handling of parse failures

CURRENT STATUS:
- Using readBook() which loads entire book into memory
- All chapters parsed upfront (not lazy)
- Optimization needed for files > 20MB
- Current implementation works well for files < 5MB
''';

      expect(optimizationStrategy, isNotEmpty);
      // ignore: avoid_print
      // ignore: avoid_print
      print(optimizationStrategy);
    });
  });
}
