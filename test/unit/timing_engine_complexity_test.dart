import 'package:flutter_test/flutter_test.dart';

import 'package:rsvp_reader/core/models/pause_config.dart';
import 'package:rsvp_reader/core/services/timing_engine.dart';
import 'package:rsvp_reader/core/services/word_complexity_analyzer.dart';
import 'package:rsvp_reader/core/services/word_tokenizer.dart';

/// Phase 5: Tests for complexity-integrated timing in the engine.
void main() {
  group('TimingEngine with complexity timing', () {
    test('engine accepts TimingConfig and applies complexity', () async {
      final engine = TimingEngine(
        wpm: 300,
        timingConfig: const TimingConfig(
          lengthThreshold: 5,
          lengthPenaltyPerChar: 0.1,
        ),
      );

      final events = <TimingEvent>[];
      final sub = engine.eventStream.listen(events.add);

      // Short word vs long word at same WPM.
      final words = WordTokenizer.tokenize('cat antidisestablishmentarianism');
      engine.startWithTokenizedWords(words: words);

      await Future.delayed(const Duration(milliseconds: 2000));
      engine.stop();
      await sub.cancel();

      expect(events.length, equals(2));

      // The long word should get more time than the short word.
      final shortDuration = events[0].expectedDurationMs;
      final longDuration = events[1].expectedDurationMs;

      expect(longDuration, greaterThan(shortDuration),
          reason: 'Long complex word gets more presentation time');

      engine.dispose();
    });

    test('complexity timing disabled returns base durations', () async {
      final engine = TimingEngine(
        wpm: 300,
        timingConfig: const TimingConfig(enabled: false),
      );

      final events = <TimingEvent>[];
      final sub = engine.eventStream.listen(events.add);

      final words = WordTokenizer.tokenize('cat antidisestablishmentarianism');
      engine.startWithTokenizedWords(words: words);

      await Future.delayed(const Duration(milliseconds: 1500));
      engine.stop();
      await sub.cancel();

      expect(events.length, equals(2));

      // Both words should get the same base duration (200ms at 300 WPM).
      expect(events[0].expectedDurationMs, equals(200));
      expect(events[1].expectedDurationMs, equals(200),
          reason: 'With complexity disabled, all words get base duration');

      engine.dispose();
    });

    test('punctuation pause is added ON TOP of complexity, not multiplied', () async {
      final engine = TimingEngine(
        wpm: 300,
        timingConfig: const TimingConfig(
          lengthThreshold: 5,
          lengthPenaltyPerChar: 0.1,
          maxComplexityMultiplier: 2.0,
        ),
        pauseConfig: const PauseConfig(periodMultiplier: 2.0),
      );

      final events = <TimingEvent>[];
      final sub = engine.eventStream.listen(events.add);

      // "end." has a period. At 300 WPM base = 200ms.
      // Period multiplier 2.0 -> pause = 200ms.
      // Complexity for "end" (3 chars, 1 syllable) ~ 1.0.
      // Total should be ~200 + 200 = 400ms, NOT 200 * 2.0 * 2.0 = 800ms.
      final words = WordTokenizer.tokenize('end.');
      engine.startWithTokenizedWords(words: words);

      await Future.delayed(const Duration(milliseconds: 1500));
      engine.stop();
      await sub.cancel();

      expect(events.length, equals(1));
      final duration = events[0].expectedDurationMs;

      // Should be around 400ms (base + period pause), not 800ms.
      expect(duration, lessThan(600),
          reason: 'Punctuation must not be multiplied by complexity');
      expect(duration, greaterThanOrEqualTo(350),
          reason: 'Period pause should still apply');

      engine.dispose();
    });

    test('setTimingConfig updates analyzer mid-session', () async {
      final engine = TimingEngine(wpm: 300);

      // Initially complexity is enabled with defaults.
      expect(engine.complexityAnalyzer.config.enabled, isTrue);

      // Disable it.
      engine.setTimingConfig(const TimingConfig(enabled: false));
      expect(engine.complexityAnalyzer.config.enabled, isFalse);

      // Re-enable with custom config.
      engine.setTimingConfig(const TimingConfig(
        lengthThreshold: 10,
        syllableBonusPerSyllable: 0.2,
      ));
      expect(engine.complexityAnalyzer.config.enabled, isTrue);
      expect(engine.complexityAnalyzer.config.lengthThreshold, equals(10));

      engine.dispose();
    });

    test('numbers get extra time in engine context', () async {
      final engine = TimingEngine(wpm: 300);

      final events = <TimingEvent>[];
      final sub = engine.eventStream.listen(events.add);

      // Number vs ordinary word of similar length.
      final words = WordTokenizer.tokenize('1234567 abcdefg');
      engine.startWithTokenizedWords(words: words);

      await Future.delayed(const Duration(milliseconds: 1500));
      engine.stop();
      await sub.cancel();

      expect(events.length, equals(2));

      // The number should get at least as much time as the word.
      expect(events[0].expectedDurationMs, greaterThanOrEqualTo(events[1].expectedDurationMs),
          reason: 'Numbers need extra processing time');

      engine.dispose();
    });

    test('currency expressions get extra time', () async {
      final engine = TimingEngine(wpm: 300);

      final events = <TimingEvent>[];
      final sub = engine.eventStream.listen(events.add);

      final words = WordTokenizer.tokenize(r'$99.99 ordinary');
      engine.startWithTokenizedWords(words: words);

      await Future.delayed(const Duration(milliseconds: 1500));
      engine.stop();
      await sub.cancel();

      expect(events.length, equals(2));
      // Currency should get more time than an ordinary word.
      expect(events[0].expectedDurationMs, greaterThan(events[1].expectedDurationMs),
          reason: 'Currency expressions need extra time');

      engine.dispose();
    });

    test('min/max duration limits are respected', () async {
      final engine = TimingEngine(
        wpm: 1000, // Very fast: base = 60ms.
        timingConfig: const TimingConfig(
          minDurationMs: 80,
          maxDurationMs: 300,
        ),
      );

      final events = <TimingEvent>[];
      final sub = engine.eventStream.listen(events.add);

      // A very long word at high WPM.
      final words = WordTokenizer.tokenize('antidisestablishmentarianism');
      engine.startWithTokenizedWords(words: words);

      await Future.delayed(const Duration(milliseconds: 1000));
      engine.stop();
      await sub.cancel();

      expect(events.length, equals(1));
      final duration = events[0].expectedDurationMs;

      expect(duration, greaterThanOrEqualTo(80),
          reason: 'Must respect minDurationMs');
      expect(duration, lessThanOrEqualTo(300),
          reason: 'Must respect maxDurationMs');

      engine.dispose();
    });
  });
}
