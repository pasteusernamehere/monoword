import 'package:flutter_test/flutter_test.dart';

import 'package:rsvp_reader/core/models/pause_config.dart';
import 'package:rsvp_reader/core/services/timing_engine.dart';
import 'package:rsvp_reader/core/services/word_complexity_analyzer.dart';
import 'package:rsvp_reader/core/services/word_tokenizer.dart';
import 'package:rsvp_reader/features/settings/application/settings_controller.dart';

/// Tests that punctuation pause multipliers from settings flow into the
/// timing engine and change emitted word durations.
///
/// Complexity timing is disabled in these tests so we isolate punctuation
/// behavior. Complexity integration is tested separately in
/// [timing_engine_complexity_test.dart].
void main() {
  const noComplexity = TimingConfig(enabled: false);

  group('TimingEngine custom PauseConfig', () {
    test('custom commaMultiplier changes emitted expectedDurationMs',
        () async {
      // At 300 WPM the base duration is 200ms per word.
      final timingEngine = TimingEngine(
        wpm: 300,
        pauseConfig: const PauseConfig(commaMultiplier: 3.0),
        timingConfig: noComplexity,
      );

      final events = <TimingEvent>[];
      final subscription = timingEngine.eventStream.listen(events.add);

      final words = WordTokenizer.tokenize('hello, world');
      timingEngine.startWithTokenizedWords(words: words);

      // Wait long enough for both words to be presented.
      await Future.delayed(const Duration(milliseconds: 1500));
      timingEngine.stop();
      await subscription.cancel();

      expect(events.length, greaterThanOrEqualTo(2));

      final commaEvent = events.firstWhere((e) => e.word == 'hello,');
      // 200ms base * 3.0 multiplier = 600ms (default would be 1.5x = 300ms)
      expect(commaEvent.expectedDurationMs, equals(600));

      final plainEvent = events.firstWhere((e) => e.word == 'world');
      // No punctuation: base duration unchanged.
      expect(plainEvent.expectedDurationMs, equals(200));

      timingEngine.dispose();
    });

    test('default config produces 1.5x comma duration', () async {
      final timingEngine = TimingEngine(wpm: 300, timingConfig: noComplexity);

      final events = <TimingEvent>[];
      final subscription = timingEngine.eventStream.listen(events.add);

      final words = WordTokenizer.tokenize('hello, world');
      timingEngine.startWithTokenizedWords(words: words);

      await Future.delayed(const Duration(milliseconds: 1500));
      timingEngine.stop();
      await subscription.cancel();

      final commaEvent = events.firstWhere((e) => e.word == 'hello,');
      // Default comma multiplier is 1.5x of 200ms base.
      expect(commaEvent.expectedDurationMs, equals(300));

      timingEngine.dispose();
    });

    test('setPauseConfig changes durations mid-session', () async {
      final timingEngine = TimingEngine(
        wpm: 300,
        pauseConfig: const PauseConfig(commaMultiplier: 1.5),
        timingConfig: noComplexity,
      );

      final events = <TimingEvent>[];
      final subscription = timingEngine.eventStream.listen(events.add);

      // First word has a comma (will be presented at default 1.5x).
      final words = WordTokenizer.tokenize('wait, wait, done.');
      timingEngine.startWithTokenizedWords(words: words);

      // Let the first word be presented (~200ms base), then change config
      // so subsequent comma words get a much longer pause.
      await Future.delayed(const Duration(milliseconds: 350));
      timingEngine.setPauseConfig(const PauseConfig(commaMultiplier: 4.0));

      await Future.delayed(const Duration(milliseconds: 2000));
      timingEngine.stop();
      await subscription.cancel();

      expect(events.length, greaterThanOrEqualTo(2));

      // First comma word used the old multiplier (1.5x of 200 = 300ms).
      final firstComma = events.firstWhere((e) => e.word == 'wait,');
      expect(firstComma.expectedDurationMs, equals(300));

      // The second comma word used the new multiplier (4.0x of 200 = 800ms).
      final commaEvents =
          events.where((e) => e.word == 'wait,').toList();
      expect(commaEvents.length, greaterThanOrEqualTo(2));
      expect(commaEvents[1].expectedDurationMs, equals(800));

      timingEngine.dispose();
    });

    test('UserSettings.toPauseConfig maps all multiplier fields', () {
      const settings = UserSettings(
        commaMultiplier: 2.5,
        periodMultiplier: 3.5,
        questionMarkMultiplier: 1.8,
        exclamationMultiplier: 2.2,
        semicolonMultiplier: 1.9,
        colonMultiplier: 1.3,
        paragraphMultiplier: 4.0,
      );

      final config = settings.toPauseConfig();

      expect(config.commaMultiplier, equals(2.5));
      expect(config.periodMultiplier, equals(3.5));
      // Question/exclamation are averaged: (1.8 + 2.2) / 2 = 2.0
      expect(config.questionExclamationMultiplier, equals(2.0));
      expect(config.semicolonMultiplier, equals(1.9));
      expect(config.colonMultiplier, equals(1.3));
      expect(config.paragraphMultiplier, equals(4.0));
    });

    test('engine built from UserSettings applies its multipliers', () async {
      // Simulates the provider wiring: settings -> PauseConfig -> engine.
      const settings = UserSettings(commaMultiplier: 2.5);

      final timingEngine = TimingEngine(
        wpm: 300,
        pauseConfig: settings.toPauseConfig(),
        timingConfig: noComplexity,
      );

      final events = <TimingEvent>[];
      final subscription = timingEngine.eventStream.listen(events.add);

      final words = WordTokenizer.tokenize('note, end.');
      timingEngine.startWithTokenizedWords(words: words);

      await Future.delayed(const Duration(milliseconds: 1500));
      timingEngine.stop();
      await subscription.cancel();

      final commaEvent = events.firstWhere((e) => e.word == 'note,');
      // 200ms base * 2.5 = 500ms
      expect(commaEvent.expectedDurationMs, equals(500));

      final periodEvent = events.firstWhere((e) => e.word == 'end.');
      // Default period multiplier 2.0: 200ms * 2.0 = 400ms
      expect(periodEvent.expectedDurationMs, equals(400));

      timingEngine.dispose();
    });
  });
}
