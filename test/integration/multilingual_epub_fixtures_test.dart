import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import 'package:rsvp_reader/core/i18n/language_profile.dart';
import 'package:rsvp_reader/core/models/epub_book.dart';
import 'package:rsvp_reader/features/epub_import/application/epub_parser_service.dart';

/// Tests that the multilingual EPUB fixtures parse correctly through the
/// real EpubParserService and that their content exercises each language's
/// punctuation conventions, segmentation, and character sets.
void main() {
  final fixtureDir = Directory('test/fixtures/epubs');

  /// Load a fixture EPUB from disk.
  Future<Uint8List> loadFixture(String name) async {
    final file = File('${fixtureDir.path}/$name');
    expect(file.existsSync(), isTrue, reason: 'Fixture $name must exist');
    return file.readAsBytes();
  }

  /// Get the first CONTENT chapter (skipping the cover at index 0).
  EpubChapter contentChapter(EpubBook book) {
    final chapters = book.chapters;
    // The cover is always the first spine item in our fixtures.
    return chapters.length > 1 ? chapters[1] : chapters.first;
  }

  group('Multilingual EPUB fixtures parse correctly', () {
    test('English fixture parses with expected chapters', () async {
      final bytes = await loadFixture('multilingual_en.epub');
      final parser = EpubParserService();
      final book = await parser.parse(bytes);

      expect(book.title, contains('English'));
      expect(book.chapters.length, greaterThanOrEqualTo(3));

      // Verify chapter content loads and contains expected punctuation.
      final ch1 = book.chapters.firstWhere(
        (c) => c.title?.contains('Standard') ?? false,
        orElse: () => contentChapter(book),
      );
      final html = await parser.loadChapterContent(bytes, ch1.contentFileName);
      expect(html, isNotNull);
      expect(html!.contains('"'), isTrue, reason: 'Quotes preserved');
      expect(html.contains('...'), isTrue, reason: 'Ellipsis preserved');
    });

    test('French fixture parses with guillemets', () async {
      final bytes = await loadFixture('multilingual_fr.epub');
      final parser = EpubParserService();
      final book = await parser.parse(bytes);

      expect(book.chapters.length, greaterThanOrEqualTo(2));

      final ch1 = contentChapter(book);
      final html = await parser.loadChapterContent(bytes, ch1.contentFileName);
      expect(html, isNotNull);
      // French guillemets must survive EPUB parsing.
      expect(html!.contains('\u00AB'), isTrue, reason: '« preserved');
      expect(html.contains('\u00BB'), isTrue, reason: '» preserved');
    });

    test('Spanish fixture parses with opening marks', () async {
      final bytes = await loadFixture('multilingual_es.epub');
      final parser = EpubParserService();
      final book = await parser.parse(bytes);

      final ch1 = contentChapter(book);
      final html = await parser.loadChapterContent(bytes, ch1.contentFileName);
      expect(html, isNotNull);
      // Opening question/exclamation marks must survive.
      expect(html!.contains('\u00BF'), isTrue, reason: '¿ preserved');
      expect(html.contains('\u00A1'), isTrue, reason: '¡ preserved');
    });

    test('German fixture parses with quotes and umlauts', () async {
      final bytes = await loadFixture('multilingual_de.epub');
      final parser = EpubParserService();
      final book = await parser.parse(bytes);

      final ch1 = contentChapter(book);
      final html = await parser.loadChapterContent(bytes, ch1.contentFileName);
      expect(html, isNotNull);
      // German quotes „ " and umlauts must survive.
      expect(html!.contains('\u201E'), isTrue, reason: '„ preserved');
      expect(html.contains('\u00E4'), isTrue, reason: 'ä preserved');
      expect(html.contains('\u00DF'), isTrue, reason: 'ß preserved');
    });

    test('Japanese fixture parses with full-width punctuation', () async {
      final bytes = await loadFixture('multilingual_ja.epub');
      final parser = EpubParserService();
      final book = await parser.parse(bytes);

      expect(book.chapters.length, greaterThanOrEqualTo(2));

      final ch1 = contentChapter(book);
      final html = await parser.loadChapterContent(bytes, ch1.contentFileName);
      expect(html, isNotNull);
      // Full-width punctuation must survive EPUB parsing.
      expect(html!.contains('\u3002'), isTrue, reason: '。 preserved');
      expect(html.contains('\u300C'), isTrue, reason: '「 preserved');
      expect(html.contains('\u300D'), isTrue, reason: '」 preserved');
    });

    test('Chinese fixture parses with full-width punctuation', () async {
      final bytes = await loadFixture('multilingual_zh.epub');
      final parser = EpubParserService();
      final book = await parser.parse(bytes);

      final ch1 = contentChapter(book);
      final html = await parser.loadChapterContent(bytes, ch1.contentFileName);
      expect(html, isNotNull);
      expect(html!.contains('\u3002'), isTrue, reason: '。 preserved');
      expect(html.contains('\uFF0C'), isTrue, reason: '， preserved');
      expect(html.contains('\u3001'), isTrue, reason: '、 preserved');
    });

    test('Arabic fixture parses with RTL content', () async {
      final bytes = await loadFixture('multilingual_ar.epub');
      final parser = EpubParserService();
      final book = await parser.parse(bytes);

      final ch1 = contentChapter(book);
      final html = await parser.loadChapterContent(bytes, ch1.contentFileName);
      expect(html, isNotNull);
      // Arabic punctuation must survive.
      expect(html!.contains('\u061F'), isTrue, reason: '؟ preserved');
      expect(html.contains('\u060C'), isTrue, reason: '، preserved');
      // RTL body attribute present.
      expect(html.contains('dir="rtl"'), isTrue, reason: 'RTL direction set');
    });

    test('Hindi fixture parses with danda', () async {
      final bytes = await loadFixture('multilingual_hi.epub');
      final parser = EpubParserService();
      final book = await parser.parse(bytes);

      final ch1 = contentChapter(book);
      final html = await parser.loadChapterContent(bytes, ch1.contentFileName);
      expect(html, isNotNull);
      // Danda must survive.
      expect(html!.contains('\u0964'), isTrue, reason: '। preserved');
    });

    test('Thai fixture parses with Thai script', () async {
      final bytes = await loadFixture('multilingual_th.epub');
      final parser = EpubParserService();
      final book = await parser.parse(bytes);

      final ch1 = contentChapter(book);
      final html = await parser.loadChapterContent(bytes, ch1.contentFileName);
      expect(html, isNotNull);
      // Thai script must survive.
      expect(html!.contains('\u0E2A'), isTrue, reason: 'Thai script preserved');
    });

    test('Mixed fixture parses with multiple scripts', () async {
      final bytes = await loadFixture('multilingual_mixed.epub');
      final parser = EpubParserService();
      final book = await parser.parse(bytes);

      expect(book.chapters.length, greaterThanOrEqualTo(2));

      final ch1 = contentChapter(book);
      final html = await parser.loadChapterContent(bytes, ch1.contentFileName);
      expect(html, isNotNull);
      // Multiple scripts in one document (chapter 1 has Latin + French).
      expect(html!.contains('Bonjour'), isTrue);

      // Chapter 2 has CJK punctuation mixed with other scripts.
      final ch2 = book.chapters.length > 2 ? book.chapters[2] : ch1;
      final html2 = await parser.loadChapterContent(bytes, ch2.contentFileName);
      expect(html2, isNotNull);
      expect(html2!.contains('\u3002'), isTrue, reason: 'CJK punctuation');
    });
  });

  group('Fixture content exercises multilingual tokenization', () {
    test('Japanese fixture text segments via ICU', () async {
      final bytes = await loadFixture('multilingual_ja.epub');
      final parser = EpubParserService();
      final book = await parser.parse(bytes);

      // Extract text from first chapter and tokenize with Japanese profile.
      final ch1 = contentChapter(book);
      final html = await parser.loadChapterContent(bytes, ch1.contentFileName);
      final text = _htmlToText(html ?? '');

      final words = MultilingualTokenizer.tokenize(text, 'ja');
      // Spaceless Japanese text must produce multiple tokens.
      expect(words.length, greaterThan(5),
          reason: 'ICU segmentation produces many tokens from Japanese');

      // The 。 must attach to a word with hasPeriod.
      expect(words.any((w) => w.hasPeriod), isTrue,
          reason: 'Full stop 。 sets hasPeriod');
    });

    test('Chinese fixture text segments via ICU', () async {
      final bytes = await loadFixture('multilingual_zh.epub');
      final parser = EpubParserService();
      final book = await parser.parse(bytes);

      final ch1 = contentChapter(book);
      final html = await parser.loadChapterContent(bytes, ch1.contentFileName);
      final text = _htmlToText(html ?? '');

      final words = MultilingualTokenizer.tokenize(text, 'zh');
      expect(words.length, greaterThan(5),
          reason: 'ICU segmentation produces many tokens from Chinese');
      expect(words.any((w) => w.hasPeriod), isTrue);
    });

    test('Thai fixture text segments via ICU', () async {
      final bytes = await loadFixture('multilingual_th.epub');
      final parser = EpubParserService();
      final book = await parser.parse(bytes);

      final ch1 = contentChapter(book);
      final html = await parser.loadChapterContent(bytes, ch1.contentFileName);
      final text = _htmlToText(html ?? '');

      final words = MultilingualTokenizer.tokenize(text, 'th');
      expect(words.length, greaterThan(3),
          reason: 'ICU segmentation produces tokens from Thai');
    });

    test('Spanish fixture: opening marks get no pause, closing get pause', () async {
      final bytes = await loadFixture('multilingual_es.epub');
      final parser = EpubParserService();
      final book = await parser.parse(bytes);

      final ch1 = contentChapter(book);
      final html = await parser.loadChapterContent(bytes, ch1.contentFileName);
      final text = _htmlToText(html ?? '');

      final words = MultilingualTokenizer.tokenize(text, 'es');

      // Words that ONLY start with ¿ or ¡ (no trailing sentence-ender)
      // must NOT have question/exclamation flags. A word like "¡gracias!"
      // has both opening and closing marks - the CLOSING mark correctly
      // sets the flag, so only check words without trailing punctuation.
      for (final w in words) {
        if ((w.text.startsWith('\u00BF') || w.text.startsWith('\u00A1')) &&
            !w.text.endsWith('?') && !w.text.endsWith('!')) {
          expect(w.hasQuestionMark, isFalse,
              reason: 'Opening ¿ must not set hasQuestionMark on "${w.text}"');
          expect(w.hasExclamation, isFalse,
              reason: 'Opening ¡ must not set hasExclamation on "${w.text}"');
        }
      }

      // At least one word must carry the closing ? (question).
      expect(words.any((w) => w.hasQuestionMark), isTrue,
          reason: 'Closing ? sets hasQuestionMark somewhere');
    });

    test('Arabic fixture: Arabic punctuation classified correctly', () async {
      final bytes = await loadFixture('multilingual_ar.epub');
      final parser = EpubParserService();
      final book = await parser.parse(bytes);

      final ch1 = contentChapter(book);
      final html = await parser.loadChapterContent(bytes, ch1.contentFileName);
      final text = _htmlToText(html ?? '');

      final words = MultilingualTokenizer.tokenize(text, 'ar');

      // Arabic question mark ؟ must set hasQuestionMark.
      expect(words.any((w) => w.hasQuestionMark), isTrue,
          reason: 'Arabic ؟ sets hasQuestionMark');
      // Arabic comma ، must set hasComma.
      expect(words.any((w) => w.hasComma), isTrue,
          reason: 'Arabic ، sets hasComma');
    });

    test('Hindi fixture: danda sets hasPeriod', () async {
      final bytes = await loadFixture('multilingual_hi.epub');
      final parser = EpubParserService();
      final book = await parser.parse(bytes);

      final ch1 = contentChapter(book);
      final html = await parser.loadChapterContent(bytes, ch1.contentFileName);
      final text = _htmlToText(html ?? '');

      final words = MultilingualTokenizer.tokenize(text, 'hi');

      // Danda । must set hasPeriod on the word carrying it.
      expect(words.any((w) => w.hasPeriod), isTrue,
          reason: 'Danda । sets hasPeriod');
    });

    test('French fixture: guillemets attach to words', () async {
      final bytes = await loadFixture('multilingual_fr.epub');
      final parser = EpubParserService();
      final book = await parser.parse(bytes);

      final ch1 = contentChapter(book);
      final html = await parser.loadChapterContent(bytes, ch1.contentFileName);
      final text = _htmlToText(html ?? '');

      final words = MultilingualTokenizer.tokenize(text, 'fr');

      // Guillemets must appear in token text (attached to words).
      final joined = words.map((w) => w.text).join();
      expect(joined.contains('\u00AB'), isTrue, reason: '« appears in tokens');
      expect(joined.contains('\u00BB'), isTrue, reason: '» appears in tokens');

      // The word carrying ! must have hasExclamation.
      expect(words.any((w) => w.hasExclamation), isTrue);
    });

    test('German fixture: compound words stay intact', () async {
      final bytes = await loadFixture('multilingual_de.epub');
      final parser = EpubParserService();
      final book = await parser.parse(bytes);

      // Chapter 2 has compound words (index 2 = second content chapter).
      final ch2 = book.chapters.length > 2 ? book.chapters[2] : contentChapter(book);
      final html = await parser.loadChapterContent(bytes, ch2.contentFileName);
      final text = _htmlToText(html ?? '');

      final words = MultilingualTokenizer.tokenize(text, 'de');

      // The long compound word must be a single token.
      expect(
        words.any((w) => w.text.contains('Donaudampfschifffahrtsgesellschaft')),
        isTrue,
        reason: 'German compound word stays as one token',
      );
    });
  });

  group('All fixtures are valid EPUBs', () {
    test('every multilingual fixture parses without error', () async {
      final parser = EpubParserService();
      final files = fixtureDir
          .listSync()
          .whereType<File>()
          .where((f) => f.path.contains('multilingual_'))
          .toList();

      expect(files.length, equals(12),
          reason: 'All 12 multilingual fixtures present');

      for (final file in files) {
        final bytes = await file.readAsBytes();
        final book = await parser.parse(bytes);
        expect(book.chapters, isNotEmpty,
            reason: '${file.path} must have chapters');
        expect(book.title, isNotEmpty,
            reason: '${file.path} must have a title');
      }
    });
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
