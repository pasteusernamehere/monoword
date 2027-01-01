import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:icu_kit/icu_kit.dart';
import 'package:monoword/core/i18n/language_detector.dart';
import 'package:monoword/core/services/html_to_text.dart';
import 'package:monoword/core/services/word_tokenizer.dart';
import 'package:monoword/features/epub_import/application/epub_parser_service.dart';

import '../helpers/epub_builder.dart';

void main() {
  final parser = EpubParserService();

  test('reads metadata, chapters in order and the cover', () async {
    final book = await parser.parse(
      buildEpub(
        title: 'A Title',
        author: 'An Author',
        language: 'fr',
        cover: pixelPng,
        chapters: {'One': '<p>1</p>', 'Two': '<p>2</p>', 'Three': '<p>3</p>'},
      ),
    );
    expect((book.title, book.author, book.language),
        ('A Title', 'An Author', 'fr'));
    expect(book.chapters.map((chapter) => chapter.title),
        ['One', 'Two', 'Three']);
    expect(book.coverImageBytes, pixelPng);
  });

  test('leaves out pages without text before the first one with text',
      () async {
    final book = await EpubParserService().parse(
      buildEpub(
        chapters: {
          'Start': '<img src="cover.png"/>',
          'Half title': '<div><img src="title.png"/></div>',
          'One': '<p>one</p>',
          'Map': '<img src="map.png"/>',
          'Two': '<p>two</p>',
        },
      ),
    );
    expect(book.chapters.map((c) => c.title), ['One', 'Map', 'Two']);
  });

  test('keeps the pages of a book without any text', () async {
    final book = await EpubParserService().parse(
      buildEpub(chapters: {'Picture': '<img src="a.png"/>'}),
    );
    expect(book.chapters, hasLength(1));
  });

  test('does not use the name of a file as a title', () async {
    final book = await EpubParserService().parse(
      // Without a title, the parser package looks for one in the page.
      buildEpub(chapters: {'One': '<p>one</p>', '': '<img src="map.png"/>'}),
    );
    expect(book.chapters.map((c) => c.title), ['One', null]);
  });

  test('leaves out missing metadata and a missing cover', () async {
    final book = await parser.parse(
      buildEpub(title: ' ', author: '', chapters: {'One': '<p>1</p>'}),
    );
    expect((book.title, book.author), (null, null));
    expect(book.coverImageBytes, isNull);
  });

  test('loads the text of one chapter', () async {
    final bytes = buildEpub(chapters: {'One': '<p>1</p>', 'Two': '<p>2</p>'});
    final book = await parser.parse(bytes);
    final html = await parser.loadChapterContent(
      bytes,
      book.chapters[1].contentFileName,
    );
    expect(htmlToText(html!), '2');
    expect(await parser.loadChapterContent(bytes, 'none.xhtml'), isNull);
  });

  test('rejects what is not an EPUB', () {
    expect(
      () => parser.parse(Uint8List.fromList([1, 2, 3])),
      throwsA(isA<FormatException>()),
    );
  });

  group('real files', () {
    setUpAll(IcuKit.init);

    Future<void> read(
      String name, {
      required String language,
      required List<String> containing,
    }) async {
      final bytes = File('test/fixtures/epubs/$name.epub').readAsBytesSync();
      final book = await parser.parse(bytes);
      final text = StringBuffer();
      for (final chapter in book.chapters) {
        final html =
            await parser.loadChapterContent(bytes, chapter.contentFileName);
        text.writeln(htmlToText(html!));
      }

      final profile =
          LanguageDetector.detect('$text', declared: book.language);
      expect(profile.locale, language);
      final words = WordTokenizer.tokenize('$text', profile);
      expect(words.length, greaterThan(20));
      expect(words.any((word) => word.pause?.endsSentence ?? false), isTrue);
      for (final part in containing) {
        expect('$text', contains(part));
      }
    }

    const files = {
      'en': ['.'],
      'fr': ['«', '»'],
      'es': ['¿', '¡'],
      'de': ['„', 'ä', 'ß'],
      'it': ['È'],
      'pt': ['É'],
      'ja': ['。', '「', '」'],
      'zh': ['。', '，', '、'],
      'ar': ['؟', '،'],
      'hi': ['।'],
    };
    for (final MapEntry(key: language, value: characters) in files.entries) {
      test(
        'in "$language" are recognized and split into words',
        () => read(
          'multilingual_$language',
          language: language,
          containing: characters,
        ),
      );
    }

    test('of many chapters', () async {
      final bytes = File('test/fixtures/epubs/moby_dick.epub').readAsBytesSync();
      expect((await parser.parse(bytes)).chapters, hasLength(10));
    });
  });
}
