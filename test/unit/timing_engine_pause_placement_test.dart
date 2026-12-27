import 'package:flutter_test/flutter_test.dart';

import 'package:rsvp_reader/core/models/pause_config.dart';
import 'package:rsvp_reader/core/services/timing_engine.dart';
import 'package:rsvp_reader/core/services/word_complexity_analyzer.dart';
import 'package:rsvp_reader/core/services/word_tokenizer.dart';

/// Tests that punctuation pauses are applied to the CORRECT word:
/// the pause after a period on word N must keep word N on screen longer,
/// not delay the appearance of word N+1.
///
/// Scheduling model under test (display-before-emit):
///   wait(duration(word[i])) -> emit(word[i]) -> wait(duration(word[i+1])) -> ...
/// Word W is on screen for exactly duration(W) before the next word replaces
/// it. The event timestamp marks when W appears; the NEXT event's timestamp
/// marks when W is replaced. Therefore:
///   hold(W) = events[i+1].timestamp - events[i].timestamp == duration(W).
///
/// Complexity timing is disabled in these tests so we isolate punctuation
/// placement behavior. Complexity integration is tested separately in
/// [timing_engine_complexity_test.dart].
void main() {
  const noComplexity = TimingConfig(enabled: false);

  group('TimingEngine pause placement', () {
    test('period pause holds ON the period word, not the next word',
        () async {
      // 300 WPM => 200ms base per word. Default period multiplier 2.0
      // => "end." held for 400ms; following words get base only.
      final engine = TimingEngine(wpm: 300, timingConfig: noComplexity);

      final events = <TimingEvent>[];
      final subscription = engine.eventStream.listen(events.add);

      final words = WordTokenizer.tokenize('The end. Then more.');
      engine.startWithTokenizedWords(words: words);

      await Future.delayed(const Duration(milliseconds: 3000));
      engine.stop();
      await subscription.cancel();

      // 'The', 'end.', 'Then', 'more.' = 4 words.
      expect(events.length, equals(4),
          reason: 'All 4 words should be presented');

      // Scheduling model: wait base -> emit W -> hold pause(W) -> next.
      // So the gap from event[i] to event[i+1] equals base + pause(word i).
      final theHold = events[1].timestamp.difference(events[0].timestamp);
      final endHold = events[2].timestamp.difference(events[1].timestamp);
      final thenHold = events[3].timestamp.difference(events[2].timestamp);

      // ignore: avoid_print
      print('The held ${theHold.inMilliseconds}ms (expect ~200, no pause)');
      // ignore: avoid_print
      print('end. held ${endHold.inMilliseconds}ms '
          '(expect ~400 = 200 base + 200 period pause)');
      // ignore: avoid_print
      print('Then held ${thenHold.inMilliseconds}ms (expect ~200, no pause)');

      // The period pause lands ON "end.": it stays on screen ~400ms.
      expect(endHold.inMilliseconds, greaterThanOrEqualTo(350),
          reason: 'Period pause must hold ON the period word');
      expect(endHold.inMilliseconds, lessThan(550));

      // Unpunctuated words get base duration only - no pause leaked onto
      // them or onto the word after the period.
      expect(theHold.inMilliseconds, greaterThanOrEqualTo(180));
      expect(theHold.inMilliseconds, lessThan(350));
      expect(thenHold.inMilliseconds, greaterThanOrEqualTo(180));
      expect(thenHold.inMilliseconds, lessThan(350),
          reason: 'Word after the period gets no extra pause of its own');

      // The emitted durations belong to the punctuated word itself.
      expect(events[1].word, equals('end.'));
      expect(events[1].expectedDurationMs, equals(400));
      expect(events[2].word, equals('Then'));
      expect(events[2].expectedDurationMs, equals(200),
          reason: 'Word after the period gets base duration only');

      engine.dispose();
    });

    test('comma pause holds ON the comma word', () async {
      final engine = TimingEngine(wpm: 300, timingConfig: noComplexity);

      final events = <TimingEvent>[];
      final subscription = engine.eventStream.listen(events.add);

      final words = WordTokenizer.tokenize('first, second third');
      engine.startWithTokenizedWords(words: words);

      await Future.delayed(const Duration(milliseconds: 2500));
      engine.stop();
      await subscription.cancel();

      expect(events.length, equals(3));

      // Gap from event[i] to event[i+1] = base + pause(word i).
      final commaHold = events[1].timestamp.difference(events[0].timestamp);
      final plainHold = events[2].timestamp.difference(events[1].timestamp);

      // ignore: avoid_print
      print('first, held ${commaHold.inMilliseconds}ms '
          '(expect ~300 = 200 base + 100 comma pause)');
      // ignore: avoid_print
      print('second held ${plainHold.inMilliseconds}ms '
          '(expect ~200, no pause leaked)');

      // The comma pause lands ON "first,": it stays on screen ~300ms.
      expect(commaHold.inMilliseconds, greaterThanOrEqualTo(250),
          reason: 'Comma pause must hold ON the comma word');
      expect(commaHold.inMilliseconds, lessThan(450));

      // "second" (no punctuation) gets base only - no pause leaked onto it.
      expect(plainHold.inMilliseconds, greaterThanOrEqualTo(180));
      expect(plainHold.inMilliseconds, lessThan(350),
          reason: 'No pause expected after unpunctuated word');

      engine.dispose();
    });

    test('custom period multiplier changes the hold on that word',
        () async {
      // Custom 4.0x period multiplier => "end." held ~800ms.
      final engine = TimingEngine(
        wpm: 300,
        pauseConfig: const PauseConfig(periodMultiplier: 4.0),
        timingConfig: noComplexity,
      );

      final events = <TimingEvent>[];
      final subscription = engine.eventStream.listen(events.add);

      final words = WordTokenizer.tokenize('The end. Next.');
      engine.startWithTokenizedWords(words: words);

      await Future.delayed(const Duration(milliseconds: 3000));
      engine.stop();
      await subscription.cancel();

      // 'The', 'end.', 'Next.' = 3 words.
      expect(events.length, equals(3));

      final endEvent = events.firstWhere((e) => e.word == 'end.');
      expect(endEvent.expectedDurationMs, equals(800),
          reason: 'Custom 4.0x multiplier applies to the period word');

      // Gap from "end." emission to "Next." emission = base + pause("end.")
      // = 200 + 600 = ~800ms with the custom 4.0x multiplier.
      final endIdx = events.indexOf(endEvent);
      final endHold =
          events[endIdx + 1].timestamp.difference(endEvent.timestamp);
      // ignore: avoid_print
      print('end. held ${endHold.inMilliseconds}ms with 4.0x '
          '(expect ~800ms)');
      expect(endHold.inMilliseconds, greaterThanOrEqualTo(700),
          reason: 'Custom period multiplier extends the hold on "end."');
      expect(endHold.inMilliseconds, lessThan(1000));

      engine.dispose();
    });

    test('emitted expectedDurationMs matches the word carrying punctuation',
        () async {
      final engine = TimingEngine(wpm: 300, timingConfig: noComplexity);

      final events = <TimingEvent>[];
      final subscription = engine.eventStream.listen(events.add);

      final words = WordTokenizer.tokenize('plain end.');
      engine.startWithTokenizedWords(words: words);

      await Future.delayed(const Duration(milliseconds: 2000));
      engine.stop();
      await subscription.cancel();

      expect(events.length, equals(2));

      // The event for "end." reports the multiplied duration (400ms).
      expect(events[1].word, equals('end.'));
      expect(events[1].expectedDurationMs, equals(400));

      // The event for "plain" reports base duration.
      expect(events[0].word, equals('plain'));
      expect(events[0].expectedDurationMs, equals(200));

      engine.dispose();
    });
  });
}
