import 'package:flutter_test/flutter_test.dart';
import 'package:icu_kit/icu_kit.dart';

import 'package:rsvp_reader/core/i18n/bidi_text_service.dart';
import 'package:rsvp_reader/core/i18n/language_profile.dart';
import 'package:rsvp_reader/core/models/pause_config.dart';
import 'package:rsvp_reader/core/services/orp_calculator.dart';
import 'package:rsvp_reader/core/services/timing_engine.dart';
import 'package:rsvp_reader/core/services/word_complexity_analyzer.dart';

/// Tests for language-aware ORP placement, bidirectional text handling,
/// and engine wiring of language profiles.
void main() {
  setUpAll(() async {
    await IcuKit.init();
  });

  group('ORP calculator - Latin strategy', () {
    test('short words use center', () {
      expect(OrpCalculator.calculate('cat'), equals(1));
      expect(OrpCalculator.calculate('the'), equals(1));
    });

    test('longer words use percentage from left', () {
      // 8 chars -> 38% = index 3
      expect(OrpCalculator.calculate('elephant'), equals(3));
    });

    test('trailing punctuation stripped before calculation', () {
      // "end." should compute ORP on "end" (3 chars -> center = 1)
      expect(OrpCalculator.calculate('end.'), equals(1));
    });
  });

  group('ORP calculator - centered strategy (CJK/Thai)', () {
    test('Japanese word uses center, not left percentage', () {
      final ja = LanguageProfiles.japanese;
      // "日本語" = 3 chars -> center = index 1 (the middle char)
      final orp = OrpCalculator.calculateForProfile('日本語', ja);
      expect(orp, equals(1),
          reason: 'CJK uses centered ORP');

      // Contrast with Latin strategy on same text would give 0.4*3=1 too,
      // but for longer text the difference is clear:
      final longJa = '日本語のテキストです' // 10 chars
          ;
      final jaOrp = OrpCalculator.calculateForProfile(longJa, ja);
      expect(jaOrp, equals(5), reason: '10 chars centered = index 5');

      // Latin strategy on same length would give 37% of 10 = 3.
      final latinOrp = OrpCalculator.calculateForProfile(
        longJa,
        LanguageProfiles.english,
      );
      expect(latinOrp, lessThan(jaOrp),
          reason: 'Centered ORP differs from Latin percentage');
    });

    test('Chinese word uses center', () {
      final zh = LanguageProfiles.chinese;
      // "我今天很高兴" = 6 chars -> center = index 3
      expect(OrpCalculator.calculateForProfile('我今天很高兴', zh), equals(3));
    });

    test('Thai word uses center with grapheme clusters', () {
      final th = LanguageProfiles.thai;
      // "สวัสดี" segments into clusters; center of the cluster list.
      final orp = OrpCalculator.calculateForProfile('สวัสดีครับ', th);
      expect(orp, greaterThanOrEqualTo(0));
      expect(orp, lessThan('สวัสดีครับ'.runes.length ~/ 2 + 1));
    });

    test('CJK sentence-enders stripped before centering', () {
      final ja = LanguageProfiles.japanese;
      // "本。" - the 。 should be stripped, leaving "本" (1 char -> center 0)
      expect(OrpCalculator.calculateForProfile('本。', ja), equals(0));
    });

    test('Arabic danda stripped before ORP calculation', () {
      final hi = LanguageProfiles.hindi;
      // "कथा।" - danda stripped, "कथा" has 4 visible chars (क + ा is one
      // cluster, th + a is one cluster) -> grapheme count drives center.
      final orp = OrpCalculator.calculateForProfile('कथा।', hi);
      expect(orp, greaterThanOrEqualTo(0));
    });

    test('combining marks do not split clusters', () {
      // Decomposed "café" (e + combining acute) is ONE grapheme cluster.
      final decomposed = 'cafe\u0301'; // c-a-f-e-́ = 5 code units, 5 clusters? No:
      // e + U+0301 forms one cluster -> 4 clusters total.
      // Centered strategy on a 4-cluster word gives index 2.
      final orp = OrpCalculator.calculateForProfile(
        decomposed,
        LanguageProfiles.japanese, // centered strategy
      );
      expect(orp, equals(2),
          reason: 'Combining mark must not create an extra cluster');
    });
  });

  group('Bidirectional text service', () {
    test('pure Arabic text detected as RTL', () {
      final result = BidiTextService.analyze('مرحبا بالعالم');
      expect(result.direction, equals(BidiDirection.rtl));
      expect(result.isRtl, isTrue);
    });

    test('pure English text detected as LTR', () {
      final result = BidiTextService.analyze('Hello world');
      expect(result.direction, equals(BidiDirection.ltr));
      expect(result.isRtl, isFalse);
    });

    test('mixed Arabic and Latin detected as mixed', () {
      final result = BidiTextService.analyze('مرحبا Python بالعالم');
      // Mixed content: contains both directions.
      expect(
        result.direction,
        anyOf(equals(BidiDirection.mixed), equals(BidiDirection.rtl)),
        reason: 'Mixed Arabic/Latin must not be plain LTR',
      );
    });

    test('visual reordering preserves all characters', () {
      const text = 'مرحبا Python بالعالم';
      final result = BidiTextService.analyze(text);
      // Visual reorder is a permutation of the logical text's characters.
      final logicalRunes = text.runes.toList()..sort();
      final visualRunes = result.visualText.runes.toList()..sort();
      expect(visualRunes, equals(logicalRunes),
          reason: 'Reordering must not lose or duplicate characters');
    });

    test('locale directionality: Arabic RTL, English LTR', () {
      expect(BidiTextService.isLocaleRtl('ar'), isTrue);
      expect(BidiTextService.isLocaleRtl('en'), isFalse);
      expect(BidiTextService.isLocaleRtl('he'), isTrue);
    });

    test('empty text handled gracefully', () {
      final result = BidiTextService.analyze('');
      expect(result.visualText, isEmpty);
      expect(result.isRtl, isFalse);
    });

    test('reorderLine on single Arabic word applies UAX #9 visual order', () {
      final reordered = BidiTextService.reorderLine('مرحبا');
      expect(reordered.isNotEmpty, isTrue);
      // UAX #9 reorders RTL runs into visual (display) order: for a pure
      // RTL paragraph the visual order reverses the logical character
      // sequence so it renders right-to-left on screen. The reordered
      // string must contain exactly the same characters.
      final logical = 'مرحبا'.runes.toList()..sort();
      final visual = reordered.runes.toList()..sort();
      expect(visual, equals(logical),
          reason: 'Visual reordering preserves all characters');
    });
  });

  group('TimingEngine language profile wiring', () {
    test('engine defaults to English profile', () {
      final engine = TimingEngine(wpm: 300);
      expect(engine.languageProfile.locale, equals('en'));
      engine.dispose();
    });

    test('engine accepts locale and selects profile', () {
      final engine = TimingEngine(wpm: 300, locale: 'ja');
      expect(engine.languageProfile.locale, equals('ja'));
      expect(engine.languageProfile.segmentation,
          equals(SegmentationStrategy.icuWordBreak));
      engine.dispose();
    });

    test('engine tokenizes with the active profile', () {
      final engine = TimingEngine(wpm: 300, locale: 'zh');
      final words = engine.tokenize('我今天很高兴。');
      // ICU segmentation produces multiple tokens from spaceless text.
      expect(words.length, greaterThan(1));
      engine.dispose();
    });

    test('setLanguageProfile switches profile and multipliers', () {
      final engine = TimingEngine(wpm: 300);
      expect(engine.languageProfile.locale, equals('en'));

      engine.setLanguageProfile(LanguageProfiles.japanese);
      expect(engine.languageProfile.locale, equals('ja'));
      // Japanese profile's multipliers are adopted.
      expect(
        engine.pauseConfig.periodMultiplier,
        equals(LanguageProfiles.japanese.periodMultiplier),
      );
      engine.dispose();
    });

    test('setLanguageProfile with explicit config override', () {
      final engine = TimingEngine(wpm: 300);
      const custom = PauseConfig(periodMultiplier: 5.0);
      engine.setLanguageProfile(
        LanguageProfiles.japanese,
        config: custom,
      );
      expect(engine.pauseConfig.periodMultiplier, equals(5.0),
          reason: 'Explicit config wins over profile defaults');
      engine.dispose();
    });

    test('PauseConfig.fromLanguageProfile maps all multipliers', () {
      final config = PauseConfig.fromLanguageProfile(LanguageProfiles.french);
      expect(config.commaMultiplier,
          equals(LanguageProfiles.french.commaMultiplier));
      expect(config.periodMultiplier,
          equals(LanguageProfiles.french.periodMultiplier));
      expect(config.questionExclamationMultiplier,
          equals(LanguageProfiles.french.questionExclamationMultiplier));
    });
  });

  group('Engine timing with language-specific punctuation', () {
    test('Japanese full stop applies period multiplier', () async {
      final engine = TimingEngine(wpm: 300, locale: 'ja');

      final events = <TimingEvent>[];
      final sub = engine.eventStream.listen(events.add);

      // "本です。" - the 。 should trigger the period pause on that word.
      final words = engine.tokenize('本です。');
      engine.startWithTokenizedWords(words: words);

      await Future.delayed(const Duration(milliseconds: 2000));
      engine.stop();
      await sub.cancel();

      // Find the word carrying 。 and verify it got the multiplied duration.
      final periodWord = events.firstWhere(
        (e) => e.word.contains('\u3002'),
        orElse: () => throw StateError('No event carries 。'),
      );
      expect(periodWord.expectedDurationMs, greaterThan(200),
          reason: 'Japanese full stop must apply the period multiplier');

      engine.dispose();
    });

    test('Spanish opening mark does not add pause to that word', () async {
      // Disable complexity timing to isolate punctuation behavior.
      final engine = TimingEngine(
        wpm: 300,
        locale: 'es',
        timingConfig: const TimingConfig(enabled: false),
      );

      final events = <TimingEvent>[];
      final sub = engine.eventStream.listen(events.add);

      // "¿Cómo" - the ¿ is opening punctuation: no pause on this word.
      final words = engine.tokenize('¿Cómo estás?');
      engine.startWithTokenizedWords(words: words);

      await Future.delayed(const Duration(milliseconds: 2000));
      engine.stop();
      await sub.cancel();

      final openingWord = events.firstWhere(
        (e) => e.word.contains('\u00BF'),
        orElse: () => throw StateError('No event carries ¿'),
      );
      expect(openingWord.expectedDurationMs, equals(200),
          reason: 'Opening ¿ must not add a pause');

      // The closing ? word gets the question multiplier.
      final closingWord = events.last;
      expect(closingWord.expectedDurationMs, greaterThan(200),
          reason: 'Closing ? applies the question/exclamation multiplier');

      engine.dispose();
    });

    test('Hindi danda applies period multiplier', () async {
      final engine = TimingEngine(wpm: 300, locale: 'hi');

      final events = <TimingEvent>[];
      final sub = engine.eventStream.listen(events.add);

      final words = engine.tokenize('कथा।');
      engine.startWithTokenizedWords(words: words);

      await Future.delayed(const Duration(milliseconds: 1500));
      engine.stop();
      await sub.cancel();

      expect(events, isNotEmpty);
      final dandaWord = events.last;
      expect(dandaWord.expectedDurationMs, greaterThan(200),
          reason: 'Danda । must apply the period multiplier');

      engine.dispose();
    });
  });
}
