import 'package:flutter_test/flutter_test.dart';
import 'package:icu_kit/icu_kit.dart';
import 'package:monoword/core/i18n/language_profile.dart';
import 'package:monoword/core/services/word_tokenizer.dart';

void main() {
  setUpAll(IcuKit.init);

  List<String> texts(String text, [LanguageProfile? language]) =>
      WordTokenizer.tokenize(text, language ?? LanguageProfile.english)
          .map((word) => word.text)
          .toList();

  Punctuation? pause(String word, [LanguageProfile? language]) =>
      (language ?? LanguageProfile.english).pauseAfter(word);

  test('splits at any whitespace and keeps punctuation', () {
    expect(texts('  Hello,\tworld!\n Bye. '), ['Hello,', 'world!', 'Bye.']);
    expect(texts(''), isEmpty);
    expect(texts(' \n\n '), isEmpty);
  });

  test('only the first word after a blank line starts a paragraph', () {
    final words = WordTokenizer.tokenize('a b\nc\n\nd e\n \nf');
    expect(
      words.where((word) => word.isParagraphStart).map((word) => word.text),
      ['d', 'f'],
    );
  });

  group('pauses', () {
    test('follow the punctuation at the end of the word', () {
      expect(pause('word'), isNull);
      expect(pause('one,'), Punctuation.comma);
      expect(pause('one;'), Punctuation.semicolon);
      expect(pause('one:'), Punctuation.colon);
      expect(pause('one.'), Punctuation.period);
      expect(pause('one…'), Punctuation.period);
      expect(pause('one?'), Punctuation.questionMark);
      expect(pause('one!'), Punctuation.exclamationMark);
      expect(pause('one—'), isNull);
    });

    test('ignore punctuation inside the word', () {
      for (final word in ['3.14', '10:30', "don't", 'don’t', '1,000']) {
        expect(pause(word), isNull, reason: word);
      }
    });

    test('see through closing quotes and brackets', () {
      expect(pause('end.”'), Punctuation.period);
      expect(pause('end.’'), Punctuation.period);
      expect(pause("end?'"), Punctuation.questionMark);
      expect(pause('(end)'), isNull);
      expect(pause('(end),'), Punctuation.comma);
    });

    test('count a run of marks once, by its first sentence end', () {
      expect(pause('what?!'), Punctuation.questionMark);
      expect(pause('etc.,'), Punctuation.period);
      expect(pause('said,—'), Punctuation.comma);
    });

    test('know the marks of each language', () {
      expect(pause('fin ! »', LanguageProfile.french),
          Punctuation.exclamationMark);
      expect(pause('¿qué', LanguageProfile.spanish), isNull);
      expect(pause('¿qué?', LanguageProfile.spanish), Punctuation.questionMark);
      expect(pause('Ende.“', LanguageProfile.german), Punctuation.period);
      expect(pause('Ende.«', LanguageProfile.german), Punctuation.period);
      expect(pause('مرحبا،', LanguageProfile.arabic), Punctuation.comma);
      expect(pause('حالك؟', LanguageProfile.arabic), Punctuation.questionMark);
      expect(pause('है।', LanguageProfile.hindi), Punctuation.period);
      expect(pause('世界，', LanguageProfile.chinese), Punctuation.comma);
      expect(pause('です。」', LanguageProfile.japanese), Punctuation.period);
    });
  });

  group('free-standing marks', () {
    test('join their neighbours in French', () {
      expect(
        texts('Il a dit : « Bonjour ! »', LanguageProfile.french),
        ['Il', 'a', 'dit :', '« Bonjour ! »'],
      );
    });

    test('a dash is shown on its own', () {
      expect(texts('one — two'), ['one', '—', 'two']);
    });

    test('an opening mark at the very end is not lost', () {
      expect(texts('one ('), ['one', '(']);
    });
  });

  group('languages without spaces', () {
    test('Chinese', () {
      final words = WordTokenizer.tokenize('你好！世界。', LanguageProfile.chinese);
      expect(words.map((word) => word.text), ['你好！', '世界。']);
      expect(
        words.map((word) => word.pause),
        [Punctuation.exclamationMark, Punctuation.period],
      );
    });

    test('Japanese', () {
      final words = texts('「日本」です。', LanguageProfile.japanese);
      expect(words.first, '「日本」');
      expect(words.last, endsWith('。'));
    });

    test('Thai', () {
      const text = 'สวัสดีครับยินดีต้อนรับ';
      final words = texts(text, LanguageProfile.thai);
      expect(words.length, greaterThan(2));
      expect(words.join(), text);
    });

    test('mark paragraphs', () {
      final words =
          WordTokenizer.tokenize('你好。\n\n世界很大。', LanguageProfile.chinese);
      expect(
        words.where((word) => word.isParagraphStart).map((word) => word.text),
        ['世界'],
      );
    });
  });

  test('a very long chapter is split quickly', () {
    final text = 'The quick, brown fox. ' * 50000;
    final watch = Stopwatch()..start();
    expect(WordTokenizer.tokenize(text), hasLength(200000));
    expect(watch.elapsed, lessThan(const Duration(seconds: 5)));
  });

  group('sentences', () {
    List<String> starts(String text, LanguageProfile language) => [
          for (final word in WordTokenizer.tokenize(text, language))
            if (word.isSentenceStart) word.text,
        ];

    const en = LanguageProfile.english;
    for (final (name, language, text, expected) in [
      ('start after an end mark', en, 'One two. Three? Go! Yes: one; two.',
          ['One', 'Three?', 'Go!', 'Yes:']),
      ('start with a paragraph', en, 'The Title\n\nOne two', ['The', 'One']),
      ('go on after a title', en, 'He met Mr. Smith (Mrs. Jones). Then left.',
          ['He', 'Then']),
      ('go on after a title in capitals', en, 'SEE DR. WHO. NOW.',
          ['SEE', 'NOW.']),
      ('go on after initials', en, 'By J. R. R. Tolkien and C.S. Lewis. Both.',
          ['By', 'Both.']),
      ('end after the word I', en, 'It was I. Nobody knew.', ['It', 'Nobody']),
      ('go on in lower case', en, '“Stop!” he cried. “Why?” Well… maybe.',
          ['“Stop!”', '“Why?”', 'Well…']),
      ('can start with a number', en, 'It ended. 1984 came.', ['It', '1984']),
      ('German', LanguageProfile.german,
          'Hr. Braun kam, z. B. Montag. Dann ging er.', ['Hr.', 'Dann']),
      ('French', LanguageProfile.french,
          '« Oui ! » dit M. Dupont à Mme. Roy. Il part.', ['« Oui ! »', 'Il']),
      ('Spanish', LanguageProfile.spanish,
          'Vino el Sr. García. ¿Quién? Nadie.', ['Vino', '¿Quién?', 'Nadie.']),
      ('Italian', LanguageProfile.italian, 'Ecco il Sig. Rossi. Poi parte.',
          ['Ecco', 'Poi']),
      ('Portuguese', LanguageProfile.portuguese,
          'Chegou o Sr. Silva. Depois saiu.', ['Chegou', 'Depois']),
      ('Arabic', LanguageProfile.arabic, 'من هذا؟ هذا أبي.', ['من', 'هذا']),
    ]) {
      test(name, () => expect(starts(text, language), expected));
    }
  });
}
