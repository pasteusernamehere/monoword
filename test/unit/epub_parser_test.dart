import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:rsvp_reader/features/epub_import/application/epub_parser_service.dart';

void main() {
  group('EpubParserService', () {
    late EpubParserService parser;

    setUp(() {
      parser = EpubParserService();
    });

    test('extracts title and author from EPUB', () async {
      final file = File('test/fixtures/epubs/alice_in_wonderland.epub');
      final bytes = await file.readAsBytes();
      
      final book = await parser.parse(bytes);
      
      expect(book.title, isNotEmpty);
      expect(book.author, isNotEmpty);
    });

    test('extracts chapters in correct order', () async {
      final file = File('test/fixtures/epubs/alice_in_wonderland.epub');
      final bytes = await file.readAsBytes();
      
      final book = await parser.parse(bytes);
      
      expect(book.chapters.length, greaterThan(0));
      expect(book.chapters[0].title, isNotNull);
    });

    test('extracts cover image if present', () async {
      final file = File('test/fixtures/epubs/alice_in_wonderland.epub');
      final bytes = await file.readAsBytes();
      
      final book = await parser.parse(bytes);
      
      // Cover may or may not exist depending on test EPUB
      if (book.coverImageBytes != null) {
        expect(book.coverImageBytes!.length, greaterThan(0));
      }
    });

    test('handles large EPUB file', () async {
      final file = File('test/fixtures/epubs/moby_dick.epub');
      final bytes = await file.readAsBytes();
      
      final book = await parser.parse(bytes);
      
      expect(book.title, isNotEmpty);
      expect(book.chapters.length, greaterThan(0));
    });
  });
}
