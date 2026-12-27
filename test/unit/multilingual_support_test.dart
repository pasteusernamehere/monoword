import 'package:flutter_test/flutter_test.dart';
import 'package:icu_kit/icu_kit.dart';

import 'package:rsvp_reader/core/i18n/language_profile.dart';

/// Phase 4 multilingual support tests.
///
/// Verifies language profiles, punctuation conventions, segmentation and
/// text direction for every supported language, plus mixed-language docs.
void main() {
  setUpAll(() async {
    await IcuKit.init();
  });

  group('Language profile registry', () {
    test('all supported languages have profiles', () {
      final locales = LanguageProfiles.all.map((p) => p.locale).toList();
      expect(locales, containsAll([
        'en', // English
        'fr', // French
        'es', // Spanish
        'de', // German
        'it', // Italian
        'pt', // Portuguese
        'ja', // Japanese
        'zh', // Chinese
        'ar', // Arabic
        'hi', // Hindi (Indic danda)
        'th', // Thai
      ]));
    });

    test('locale lookup falls back to primary subtag', () {
      expect(LanguageProfiles.forLocale('en-US').locale, equals('en'));
      expect(LanguageProfiles.forLocale('fr_FR').locale, equals('fr'));
      expect(LanguageProfiles.forLocale('xx-unknown').locale, equals('en'),
          reason: 'Unknown locales fall back to English');
    });

    test('Arabic is RTL, all others are LTR', () {
      for (final profile in LanguageProfiles.all) {
        if (profile.locale == 'ar') {
          expect(profile.isRtl, isTrue, reason: 'Arabic must be RTL');
        } else {
          expect(profile.isRtl, isFalse,
              reason: '${profile.locale} should be LTR');
        }
      }
    });

    test('CJK and Thai use ICU word-break segmentation', () {
      final icuLocales = LanguageProfiles.all
          .where((p) => p.segmentation == SegmentationStrategy.icuWordBreak)
          .map((p) => p.locale)
          .toSet();
      expect(icuLocales, containsAll(['ja', 'zh', 'th']));
    });

    test('CJK and Thai use centered ORP strategy', () {
      for (final locale in ['ja', 'zh', 'th']) {
        final profile = LanguageProfiles.forLocale(locale);
        expect(profile.orpStrategy, equals(OrpStrategy.centered),
            reason: '$locale should use centered ORP');
      }
    });
  });

  group('English punctuation', () {
    test('standard sentence punctuation classified correctly', () {
      final en = LanguageProfiles.english;

      expect(en.classifyTrailingPunctuation('end.'),
          equals(PunctuationRole.period));
      expect(en.classifyTrailingPunctuation('really?'),
          equals(PunctuationRole.questionMark));
      expect(en.classifyTrailingPunctuation('wow!'),
          equals(PunctuationRole.exclamationMark));
      expect(en.classifyTrailingPunctuation('wait,'),
          equals(PunctuationRole.comma));
      expect(en.classifyTrailingPunctuation('clause;'),
          equals(PunctuationRole.semicolon));
      expect(en.classifyTrailingPunctuation('intro:'),
          equals(PunctuationRole.colon));
      expect(en.classifyTrailingPunctuation('plain'),
          equals(PunctuationRole.none));
    });

    test('contractions and apostrophes do not create pauses', () {
      final en = LanguageProfiles.english;

      // Apostrophe inside a word is not punctuation for pause purposes.
      expect(en.classifyTrailingPunctuation("don't"),
          equals(PunctuationRole.none));
      expect(en.classifyTrailingPunctuation("it's"),
          equals(PunctuationRole.none));
    });

    test('quotation marks: closing quote after period does not double', () {
      final en = LanguageProfiles.english;

      // Period wins over the trailing closing quote - one pause, on this word.
      expect(en.classifyTrailingPunctuation('said."'),
          equals(PunctuationRole.period));
    });

    test('tokenization keeps punctuation attached to words', () {
      final words = MultilingualTokenizer.tokenize(
        'The quick brown fox.',
        'en',
      );
      expect(words.length, equals(4));
      expect(words.last.text, equals('fox.'));
      expect(words.last.hasPeriod, isTrue);
    });
  });

  group('French punctuation', () {
    test('guillemets « » are recognized as quotes', () {
      final fr = LanguageProfiles.french;

      expect(fr.ruleFor('\u00AB')?.role, equals(PunctuationRole.openingQuote));
      expect(fr.ruleFor('\u00BB')?.role, equals(PunctuationRole.closingQuote));
    });

    test('French question mark still ends the sentence', () {
      final fr = LanguageProfiles.french;

      // "Comment allez-vous ?" - the space before ? is stripped by the
      // tokenizer; the ? itself must classify as a sentence ender.
      expect(fr.classifyTrailingPunctuation('allez-vous ?'),
          equals(PunctuationRole.questionMark));
    });

    test('exclamation with French spacing', () {
      final fr = LanguageProfiles.french;
      expect(fr.classifyTrailingPunctuation('Bonjour !'),
          equals(PunctuationRole.exclamationMark));
    });

    test('colon and semicolon recognized', () {
      final fr = LanguageProfiles.french;
      expect(fr.classifyTrailingPunctuation('dit :'),
          equals(PunctuationRole.colon));
      expect(fr.classifyTrailingPunctuation('clause ;'),
          equals(PunctuationRole.semicolon));
    });

    test('tokenization of French quoted sentence', () {
      final words = MultilingualTokenizer.tokenize(
        'Il a dit : « Bonjour ! »',
        'fr',
      );

      // The guillemets should be attached to adjacent words, and the
      // exclamation must land on "Bonjour" (or its quote-attached form).
      final texts = words.map((w) => w.text).toList();
      expect(texts.any((t) => t.contains('«')), isTrue,
          reason: 'Opening guillemet should be attached');
      expect(texts.any((t) => t.contains('»')), isTrue,
          reason: 'Closing guillemet should be attached');

      // The word carrying "!" must have hasExclamation.
      final bangWord = words.firstWhere(
        (w) => w.hasExclamation,
        orElse: () => throw StateError('No word carries exclamation'),
      );
      expect(bangWord.text.contains('!'), isTrue);
    });
  });

  group('Spanish punctuation', () {
    test('opening question and exclamation marks recognized', () {
      final es = LanguageProfiles.spanish;

      expect(es.ruleFor('\u00BF')?.role, equals(PunctuationRole.openingQuote),
          reason: '¿ is opening punctuation');
      expect(es.ruleFor('\u00A1')?.role, equals(PunctuationRole.openingQuote),
          reason: '¡ is opening punctuation');
    });

    test('opening punctuation introduces NO pause', () {
      final es = LanguageProfiles.spanish;

      // A word that STARTS with ¿ has no trailing punctuation.
      expect(es.classifyTrailingPunctuation('¿Cómo'),
          equals(PunctuationRole.none));
      expect(es.classifyTrailingPunctuation('¡Qué'),
          equals(PunctuationRole.none));
    });

    test('closing punctuation determines the sentence-ending pause', () {
      final es = LanguageProfiles.spanish;

      // "estás?" - closing ? ends the sentence.
      expect(es.classifyTrailingPunctuation('estás?'),
          equals(PunctuationRole.questionMark));
      expect(es.classifyTrailingPunctuation('sorpresa!'),
          equals(PunctuationRole.exclamationMark));
    });

    test('tokenization of Spanish question', () {
      final words = MultilingualTokenizer.tokenize(
        '¿Cómo estás?',
        'es',
      );

      expect(words.length, greaterThanOrEqualTo(2));
      // First word carries the opening ¿.
      expect(words.first.text.contains('\u00BF'), isTrue);
      // Last word carries closing ? and must have hasQuestionMark.
      expect(words.last.hasQuestionMark, isTrue);
    });

    test('accented characters tokenize correctly', () {
      final words = MultilingualTokenizer.tokenize(
        '¡Qué sorpresa! Cómo estás.',
        'es',
      );
      final texts = words.map((w) => w.text).toList();
      expect(texts, contains('estás.'));
    });
  });

  group('German punctuation', () {
    test('German quotation marks „ “ recognized', () {
      final de = LanguageProfiles.german;

      expect(de.ruleFor('\u201E')?.role, equals(PunctuationRole.openingQuote),
          reason: '„ is opening');
      expect(de.ruleFor('\u201C')?.role, equals(PunctuationRole.closingQuote),
          reason: '“ closing in German convention (bottom quote closes)');
    });

    test('umlauts and ß tokenize correctly', () {
      final words = MultilingualTokenizer.tokenize(
        'Schöne Grüße, Straße.',
        'de',
      );
      final texts = words.map((w) => w.text).toList();
      expect(texts.any((t) => t.contains('ü')), isTrue);
      expect(texts.any((t) => t.contains('ß')), isTrue);
    });

    test('compound words stay as single tokens', () {
      final words = MultilingualTokenizer.tokenize(
        'Donaudampfschifffahrtsgesellschaft.',
        'de',
      );
      expect(words.length, equals(1));
      expect(words.single.text,
          equals('Donaudampfschifffahrtsgesellschaft.'));
    });

    test('period after closing quote classifies as period', () {
      final de = LanguageProfiles.german;
      // „Text.“ - the sentence ender wins over the quote.
      expect(de.classifyTrailingPunctuation('„Text."'),
          equals(PunctuationRole.period));
    });
  });

  group('Italian and Portuguese punctuation', () {
    test('Italian accented characters tokenize', () {
      final words = MultilingualTokenizer.tokenize(
        'Perché, più, così.',
        'it',
      );
      final texts = words.map((w) => w.text).toList();
      expect(texts, contains('Perché,'));
      expect(texts, contains('così.'));
    });

    test('Italian apostrophes stay attached', () {
      final words = MultilingualTokenizer.tokenize(
        "com'è l'ambiente",
        'it',
      );
      // Apostrophes are mid-word; tokens keep them.
      expect(words.map((w) => w.text), contains("com'è"));
    });

    test('Portuguese accented characters tokenize', () {
      final words = MultilingualTokenizer.tokenize(
        'São Paulo, ação, você.',
        'pt',
      );
      final texts = words.map((w) => w.text).toList();
      expect(texts.any((t) => t.contains('ã')), isTrue);
      expect(texts.any((t) => t.contains('ç')), isTrue);
    });

    test('both share common Latin punctuation rules', () {
      final it = LanguageProfiles.italian;
      final pt = LanguageProfiles.portuguese;
      expect(it.punctuationRules.length, equals(pt.punctuationRules.length));
    });
  });

  group('Japanese punctuation and segmentation', () {
    test('full-width punctuation recognized', () {
      final ja = LanguageProfiles.japanese;

      expect(ja.ruleFor('\u3002')?.role, equals(PunctuationRole.period),
          reason: '。 is the Japanese full stop');
      expect(ja.ruleFor('\u3001')?.role, equals(PunctuationRole.comma),
          reason: '、 is the ideographic comma');
      expect(ja.ruleFor('\uFF1F')?.role, equals(PunctuationRole.questionMark));
      expect(ja.ruleFor('\uFF01')?.role, equals(PunctuationRole.exclamationMark));
    });

    test('corner brackets 「」『』 recognized', () {
      final ja = LanguageProfiles.japanese;

      expect(ja.ruleFor('\u300C')?.role, equals(PunctuationRole.openingQuote),
          reason: '「 opens');
      expect(ja.ruleFor('\u300D')?.role, equals(PunctuationRole.closingQuote),
          reason: '」 closes');
      expect(ja.ruleFor('\u300E')?.role, equals(PunctuationRole.openingQuote),
          reason: '『 opens');
      expect(ja.ruleFor('\u300F')?.role, equals(PunctuationRole.closingQuote),
          reason: '』 closes');
    });

    test('full-width parentheses recognized', () {
      final ja = LanguageProfiles.japanese;

      expect(ja.ruleFor('\uFF08')?.role, equals(PunctuationRole.openingBracket));
      expect(ja.ruleFor('\uFF09')?.role, equals(PunctuationRole.closingBracket));
    });

    test('no-space text is segmented by ICU', () {
      final words = MultilingualTokenizer.tokenize(
        '日本語のテキストです。',
        'ja',
      );

      // ICU word-break splits into multiple words without whitespace.
      expect(words.length, greaterThan(1),
          reason: 'Japanese has no spaces; ICU must segment');
      expect(words.any((w) => w.hasPeriod), isTrue,
          reason: 'The 。 must attach to the last word as period');
    });

    test('sentence-ending pause lands on the full stop word', () {
      final words = MultilingualTokenizer.tokenize(
        'これは本です。それは机です。',
        'ja',
      );

      // Find words ending with 。 and verify they carry hasPeriod.
      for (final w in words) {
        if (w.text.endsWith('\u3002')) {
          expect(w.hasPeriod, isTrue,
              reason: '"${w.text}" ends with 。 but hasPeriod is false');
        }
      }
    });

    test('opening bracket attaches forward to next word', () {
      final words = MultilingualTokenizer.tokenize(
        '「日本語」',
        'ja',
      );
      // The 「 should attach to the following segment.
      expect(words.isNotEmpty, isTrue);
      final joined = words.map((w) => w.text).join();
      expect(joined.contains('「'), isTrue);
    });
  });

  group('Chinese punctuation and segmentation', () {
    test('full-width punctuation recognized', () {
      final zh = LanguageProfiles.chinese;

      expect(zh.ruleFor('\u3002')?.role, equals(PunctuationRole.period));
      expect(zh.ruleFor('\uFF0C')?.role, equals(PunctuationRole.comma),
          reason: '， full-width comma');
      expect(zh.ruleFor('\u3001')?.role, equals(PunctuationRole.comma),
          reason: '、 enumeration comma');
      expect(zh.ruleFor('\uFF1F')?.role, equals(PunctuationRole.questionMark));
      expect(zh.ruleFor('\uFF01')?.role, equals(PunctuationRole.exclamationMark));
    });

    test('word segmentation works without spaces', () {
      final words = MultilingualTokenizer.tokenize(
        '我今天很高兴。',
        'zh',
      );

      expect(words.length, greaterThan(1),
          reason: 'Chinese has no spaces; ICU must segment');
      // Reconstructing the text should recover the original characters.
      final joined = words.map((w) => w.text).join();
      expect(joined.replaceAll(RegExp(r'\s'), ''),
          equals('我今天很高兴。'));
    });

    test('sentence-ending pause on full stop', () {
      final words = MultilingualTokenizer.tokenize(
        '你好！世界。',
        'zh',
      );

      final lastWord = words.last;
      expect(lastWord.text.endsWith('\u3002'), isTrue);
      expect(lastWord.hasPeriod, isTrue);
    });

    test('exclamation mark recognized in Chinese text', () {
      final words = MultilingualTokenizer.tokenize(
        '太好了！',
        'zh',
      );
      expect(words.any((w) => w.hasExclamation), isTrue);
    });
  });

  group('Arabic punctuation and RTL', () {
    test('Arabic-specific punctuation recognized', () {
      final ar = LanguageProfiles.arabic;

      expect(ar.ruleFor('\u060C')?.role, equals(PunctuationRole.comma),
          reason: '، Arabic comma');
      expect(ar.ruleFor('\u061B')?.role, equals(PunctuationRole.semicolon),
          reason: '؛ Arabic semicolon');
      expect(ar.ruleFor('\u061F')?.role, equals(PunctuationRole.questionMark),
          reason: '؟ Arabic question mark');
    });

    test('Arabic text is RTL', () {
      final ar = LanguageProfiles.arabic;
      expect(ar.direction, equals(TextDirection.rtl));
      expect(ar.isRtl, isTrue);
    });

    test('Arabic sentence tokenization with Arabic question mark', () {
      final words = MultilingualTokenizer.tokenize(
        'كيف حالك؟',
        'ar',
      );

      expect(words.length, greaterThanOrEqualTo(2));
      // The word carrying ؟ must have hasQuestionMark.
      expect(words.any((w) => w.hasQuestionMark), isTrue,
          reason: 'Arabic question mark ؟ must set hasQuestionMark');
    });

    test('Arabic comma creates pause on that word', () {
      final words = MultilingualTokenizer.tokenize(
        'مرحبا، بالعالم',
        'ar',
      );

      // The word with ، should have hasComma.
      expect(words.any((w) => w.hasComma), isTrue);
    });

    test('mixed Arabic and Latin text detected as Arabic when dominant', () {
      final profile = LanguageDetector.detect(
        'مرحبا world هذا اختبار',
      );
      expect(profile.locale, equals('ar'));
    });
  });

  group('Indic languages (Hindi danda)', () {
    test('danda । recognized as sentence ender', () {
      final hi = LanguageProfiles.hindi;

      expect(hi.ruleFor('\u0964')?.role, equals(PunctuationRole.period),
          reason: '। danda ends a sentence');
    });

    test('double danda ॥ recognized as sentence ender', () {
      final hi = LanguageProfiles.hindi;

      expect(hi.ruleFor('\u0965')?.role, equals(PunctuationRole.period),
          reason: '॥ double danda ends a section');
    });

    test('Hindi sentence with danda tokenizes correctly', () {
      final words = MultilingualTokenizer.tokenize(
        'नमस्ते दुनिया।',
        'hi',
      );

      expect(words.length, greaterThanOrEqualTo(1));
      // The word ending with danda must carry hasPeriod.
      final lastWord = words.last;
      expect(lastWord.text.endsWith('\u0964'), isTrue);
      expect(lastWord.hasPeriod, isTrue,
          reason: 'Danda must set hasPeriod for pause timing');
    });

    test('Devanagari script detected', () {
      final profile = LanguageDetector.detect('नमस्ते दुनिया');
      expect(profile.locale, equals('hi'));
    });
  });

  group('Thai segmentation', () {
    test('Thai text is segmented without assuming whitespace', () {
      // Thai has no spaces between words in normal text.
      final words = MultilingualTokenizer.tokenize(
        'สวัสดีครับผมชื่อ',
        'th',
      );

      expect(words.length, greaterThan(1),
          reason: 'Thai must be segmented by ICU, not whitespace');
    });

    test('Thai with spaces still segments correctly', () {
      final words = MultilingualTokenizer.tokenize(
        'สวัสดีครับ ผมชื่อ',
        'th',
      );

      expect(words.length, greaterThanOrEqualTo(2));
    });

    test('Thai profile uses ICU word-break and centered ORP', () {
      final th = LanguageProfiles.thai;
      expect(th.segmentation, equals(SegmentationStrategy.icuWordBreak));
      expect(th.orpStrategy, equals(OrpStrategy.centered));
    });

    test('Thai script detected', () {
      final profile = LanguageDetector.detect('สวัสดี');
      expect(profile.locale, equals('th'));
    });
  });

  group('Language detection', () {
    test('detects English from Latin text', () {
      expect(LanguageDetector.detect('Hello world').locale, equals('en'));
    });

    test('detects Japanese when kana present (even with Han)', () {
      // Mixed kanji + hiragana is Japanese, not Chinese.
      expect(LanguageDetector.detect('日本語は面白いです').locale, equals('ja'));
    });

    test('detects Chinese from Han-only text', () {
      expect(LanguageDetector.detect('今天天气很好').locale, equals('zh'));
    });

    test('detects Arabic from Arabic script', () {
      expect(LanguageDetector.detect('مرحبا بالعالم').locale, equals('ar'));
    });

    test('detects Hindi from Devanagari', () {
      expect(LanguageDetector.detect('नमस्ते').locale, equals('hi'));
    });

    test('detects Thai from Thai script', () {
      expect(LanguageDetector.detect('สวัสดี').locale, equals('th'));
    });

    test('empty text defaults to English', () {
      expect(LanguageDetector.detect('').locale, equals('en'));
    });
  });

  group('Mixed-language documents', () {
    test('English with French quote', () {
      final words = MultilingualTokenizer.tokenize(
        'He said « hello » loudly.',
        'en',
      );
      // English profile doesn't know guillemets, but the text still
      // tokenizes without crashing and keeps characters intact.
      expect(words.isNotEmpty, isTrue);
      final joined = words.map((w) => w.text).join();
      expect(joined.contains('hello'), isTrue);
    });

    test('multilingual paragraph tokenizes per detected language', () {
      const mixed = 'Hello world. Bonjour ! ¿Cómo estás?';
      // Detection picks the dominant script (Latin -> English profile),
      // but all punctuation characters are preserved in tokens.
      final words = MultilingualTokenizer.tokenize(mixed, 'en');
      final joined = words.map((w) => w.text).join();
      expect(joined.contains('Bonjour'), isTrue);
      expect(joined.contains('estás'), isTrue);
    });

    test('Japanese text with embedded English', () {
      final words = MultilingualTokenizer.tokenize(
        'Pythonは楽しいです。',
        'ja',
      );
      // The English word "Python" should survive segmentation.
      expect(words.map((w) => w.text).join().contains('Python'), isTrue);
    });

    test('Arabic with embedded Latin numbers/text', () {
      final words = MultilingualTokenizer.tokenize(
        'مرحبا Python بالعالم',
        'ar',
      );
      expect(words.map((w) => w.text).join().contains('Python'), isTrue);
    });

    test('mixed CJK punctuation in one document', () {
      // Chinese text with both ，and 、 and 。
      final words = MultilingualTokenizer.tokenize(
        '苹果，香蕉、橙子。',
        'zh',
      );
      final joined = words.map((w) => w.text).join();
      expect(joined.contains('\uFF0C'), isTrue, reason: '， preserved');
      expect(joined.contains('\u3001'), isTrue, reason: '、 preserved');
      expect(joined.contains('\u3002'), isTrue, reason: '。 preserved');
    });
  });

  group('Punctuation timing overrides', () {
    test('each language has configurable multipliers', () {
      for (final profile in LanguageProfiles.all) {
        expect(profile.commaMultiplier, greaterThan(1.0),
            reason: '${profile.locale} comma multiplier');
        expect(profile.periodMultiplier, greaterThan(1.0),
            reason: '${profile.locale} period multiplier');
        expect(profile.questionExclamationMultiplier, greaterThan(1.0),
            reason: '${profile.locale} ?/! multiplier');
      }
    });

    test('opening punctuation rules never add pause', () {
      for (final profile in LanguageProfiles.all) {
        for (final rule in profile.punctuationRules) {
          if (rule.role == PunctuationRole.openingQuote ||
              rule.role == PunctuationRole.openingBracket) {
            expect(rule.pauseMultiplier, equals(1.0),
                reason: '${profile.locale} ${rule.character} '
                    '(opening) must not add pause');
          }
        }
      }
    });

    test('closing punctuation does not double-pause after sentence ender', () {
      // Spanish: ¿Cómo estás? - the ? is the pause; nothing after.
      final es = LanguageProfiles.spanish;
      expect(es.classifyTrailingPunctuation('estás?'),
          equals(PunctuationRole.questionMark));

      // English with closing quote after period: one role (period).
      final en = LanguageProfiles.english;
      expect(en.classifyTrailingPunctuation('word."'),
          equals(PunctuationRole.period));
    });
  });
}
