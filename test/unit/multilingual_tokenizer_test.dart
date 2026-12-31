import 'package:flutter_test/flutter_test.dart';
import 'package:icu_kit/icu_kit.dart';
import 'package:monoword/core/i18n/language_profile.dart';

void main() {
  setUpAll(IcuKit.init);

  List<String> texts(String text, String locale) => MultilingualTokenizer
      .tokenize(text, locale)
      .map((w) => w.text)
      .toList();

  test('closing punctuation stays with the preceding CJK word', () {
    final words = MultilingualTokenizer.tokenize('你好！世界。', 'zh');
    expect(words.map((w) => w.text), ['你好！', '世界。']);
    expect(words.first.hasExclamation, isTrue);
    expect(words.last.hasPeriod, isTrue);
  });

  test('quotes attach to the words they surround', () {
    final words = texts('「日本」です。', 'ja');
    expect(words.first, '「日本」');
    expect(words.last, endsWith('。'));
    expect(words, everyElement(isNot(anyOf('「', '」', '。'))));
  });

  test('segmented languages mark the first word of later paragraphs', () {
    final words = MultilingualTokenizer.tokenize('你好。\n\n世界很大。', 'zh');
    expect(
      words.where((w) => w.isParagraphStart).map((w) => w.text),
      ['世界'],
    );
    expect(words.map((w) => w.wordIndex), List.generate(words.length, (i) => i));
  });

  test('semicolons and colons are not reported as commas', () {
    final words = MultilingualTokenizer.tokenize('one; two: three,', 'en');
    expect(words.map((w) => w.hasComma), [false, false, true]);
    expect(words[0].hasSemicolon, isTrue);
    expect(words[1].hasColon, isTrue);
  });

  test('free-standing French punctuation joins the previous word', () {
    expect(texts('Il a dit : « Bonjour ! »', 'fr'),
        ['Il', 'a', 'dit :', '« Bonjour ! »']);
  });

  group('LanguageDetector', () {
    test('a stray kana does not turn an English text Japanese', () {
      expect(
        LanguageDetector.detect('The word ねこ means cat in Japanese.').locale,
        'en',
      );
    });

    test('mostly kana and kanji text is Japanese', () {
      expect(LanguageDetector.detect('Pythonは楽しいですよね。').locale, 'ja');
    });
  });
}
