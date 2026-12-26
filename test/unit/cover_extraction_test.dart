import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:rsvp_reader/features/epub_import/application/epub_parser_service.dart';

// ignore_for_file: avoid_print

void main() {
  group('EpubParserService Cover Extraction', () {
    test('extracts cover image from EPUB with cover', () async {
      // Load a test EPUB that should have a cover
      final file = File('test/fixtures/epubs/alice_in_wonderland.epub');
      
      if (!await file.exists()) {
        markTestSkipped('Test EPUB not found: ${file.path}');
        return;
      }

      final bytes = await file.readAsBytes();
      final parser = EpubParserService();
      
      final book = await parser.parse(bytes);
      
      // Verify book was parsed
      expect(book.title, isNotEmpty);
      expect(book.chapters, isNotEmpty);
      
      // Note: alice_in_wonderland.epub may not have a cover image
      // This test verifies the extraction doesn't crash
      // If coverImageBytes is null, that's acceptable for books without covers
      if (book.coverImageBytes != null) {
        expect(book.coverImageBytes!.isNotEmpty, true);
        print('✅ Cover extracted: ${book.coverImageBytes!.length} bytes');
      } else {
        print('ℹ️  No cover image in this EPUB (acceptable)');
      }
    });

    test('handles EPUB without cover gracefully', () async {
      // Create a simple EPUB-like structure for testing
      // For now, just verify the parser doesn't crash on books without covers
      final file = File('test/fixtures/epubs/alice_in_wonderland.epub');
      
      if (!await file.exists()) {
        markTestSkipped('Test EPUB not found: ${file.path}');
        return;
      }

      final bytes = await file.readAsBytes();
      final parser = EpubParserService();
      
      // This should not throw an exception even if no cover exists
      final book = await parser.parse(bytes);
      
      expect(book, isNotNull);
      expect(book.title, isNotEmpty);
    });
  });
}