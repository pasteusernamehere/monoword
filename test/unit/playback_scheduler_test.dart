import 'package:flutter_test/flutter_test.dart';

import 'package:rsvp_reader/core/models/pause_config.dart';
import 'package:rsvp_reader/core/services/playback_scheduler.dart';
import 'package:rsvp_reader/core/services/word_complexity_analyzer.dart';
import 'package:rsvp_reader/core/services/word_tokenizer.dart';

/// Phase 7: Playback scheduler and timing accuracy tests.
void main() {
  group('PlaybackScheduler - Basic playback control', () {
    test('starts and plays words', () async {
      final scheduler = PlaybackScheduler(wpm: 300);

      final events = <TimingEvent>[];
      final sub = scheduler.eventStream.listen(events.add);

      scheduler.start(words: ['hello', 'world']);

      await Future.delayed(const Duration(milliseconds: 1000));
      scheduler.stop();
      await sub.cancel();

      expect(events.length, greaterThanOrEqualTo(2));
      expect(events[0].word, equals('hello'));
      expect(events[1].word, equals('world'));

      scheduler.dispose();
    });

    test('pauses and resumes correctly', () async {
      final scheduler = PlaybackScheduler(wpm: 300);

      final events = <TimingEvent>[];
      final sub = scheduler.eventStream.listen(events.add);

      scheduler.start(words: ['one', 'two', 'three']);

      // Let first word play.
      await Future.delayed(const Duration(milliseconds: 250));
      scheduler.pause();

      expect(scheduler.state, equals(PlaybackState.paused));
      expect(scheduler.isPlaying, isFalse);

      // Wait while paused - no more events should occur.
      final eventsBeforeResume = events.length;
      await Future.delayed(const Duration(milliseconds: 500));
      expect(events.length, equals(eventsBeforeResume),
          reason: 'No events while paused');

      // Resume.
      scheduler.resume();
      expect(scheduler.state, equals(PlaybackState.playing));

      await Future.delayed(const Duration(milliseconds: 1000));
      scheduler.stop();
      await sub.cancel();

      // Should have continued from where it paused.
      expect(events.length, greaterThan(eventsBeforeResume));

      scheduler.dispose();
    });

    test('stops cleanly', () async {
      final scheduler = PlaybackScheduler(wpm: 300);

      scheduler.start(words: ['test']);
      await Future.delayed(const Duration(milliseconds: 100));
      scheduler.stop();

      expect(scheduler.state, equals(PlaybackState.stopped));
      expect(scheduler.isPlaying, isFalse);

      // No more events after stop.
      final events = <TimingEvent>[];
      final sub = scheduler.eventStream.listen(events.add);
      await Future.delayed(const Duration(milliseconds: 500));
      expect(events.length, equals(0));

      await sub.cancel();
      scheduler.dispose();
    });

    test('restarts from beginning', () async {
      final scheduler = PlaybackScheduler(wpm: 300);

      final events = <TimingEvent>[];
      final sub = scheduler.eventStream.listen(events.add);

      scheduler.start(words: ['first', 'second']);
      await Future.delayed(const Duration(milliseconds: 500));

      scheduler.restart();
      await Future.delayed(const Duration(milliseconds: 500));
      scheduler.stop();
      await sub.cancel();

      // Should have restarted from 'first'.
      expect(events.any((e) => e.word == 'first'), isTrue);

      scheduler.dispose();
    });
  });

  group('PlaybackScheduler - Navigation', () {
    test('nextWord moves forward without restart', () async {
      final scheduler = PlaybackScheduler(wpm: 300);

      final events = <TimingEvent>[];
      final sub = scheduler.eventStream.listen(events.add);

      scheduler.start(words: ['one', 'two', 'three', 'four']);
      await Future.delayed(const Duration(milliseconds: 250));

      final initialIndex = scheduler.currentIndex;
      scheduler.nextWord();

      expect(scheduler.currentIndex, equals(initialIndex + 1));

      await Future.delayed(const Duration(milliseconds: 500));
      scheduler.stop();
      await sub.cancel();

      scheduler.dispose();
    });

    test('previousWord moves backward without restart', () async {
      final scheduler = PlaybackScheduler(wpm: 300);

      final events = <TimingEvent>[];
      final sub = scheduler.eventStream.listen(events.add);

      scheduler.start(words: ['one', 'two', 'three']);
      await Future.delayed(const Duration(milliseconds: 500));

      scheduler.previousWord();
      expect(scheduler.currentIndex, equals(1)); // Moved back from 2 to 1

      await Future.delayed(const Duration(milliseconds: 500));
      scheduler.stop();
      await sub.cancel();

      scheduler.dispose();
    });

    test('seekTo jumps to specific index', () async {
      final scheduler = PlaybackScheduler(wpm: 300);

      final events = <TimingEvent>[];
      final sub = scheduler.eventStream.listen(events.add);

      scheduler.start(words: ['a', 'b', 'c', 'd', 'e']);
      await Future.delayed(const Duration(milliseconds: 250));

      scheduler.seekTo(3);
      expect(scheduler.currentIndex, equals(3));

      await Future.delayed(const Duration(milliseconds: 500));
      scheduler.stop();
      await sub.cancel();

      // Should continue from index 3.
      expect(events.any((e) => e.wordIndex >= 3), isTrue);

      scheduler.dispose();
    });

    test('seekTo clamps to valid range', () {
      final scheduler = PlaybackScheduler(wpm: 300);
      scheduler.start(words: ['one', 'two']);

      scheduler.seekTo(-1);
      expect(scheduler.currentIndex, equals(0),
          reason: 'Negative index clamped to 0');

      scheduler.seekTo(100);
      expect(scheduler.currentIndex, lessThan(2),
          reason: 'Out of range index clamped');

      scheduler.stop();
      scheduler.dispose();
    });
  });

  group('PlaybackScheduler - WPM changes', () {
    test('setWpm changes speed without skipping words', () async {
      final scheduler = PlaybackScheduler(wpm: 300);

      final events = <TimingEvent>[];
      final sub = scheduler.eventStream.listen(events.add);

      scheduler.start(words: ['slow', 'words', 'here']);
      await Future.delayed(const Duration(milliseconds: 300));

      // Change to faster WPM.
      scheduler.setWpm(600);
      expect(scheduler.wpm, equals(600));

      await Future.delayed(const Duration(milliseconds: 500));
      scheduler.stop();
      await sub.cancel();

      // Should not have skipped any words unexpectedly.
      final indices = events.map((e) => e.wordIndex).toList();
      expect(indices, equals(List.generate(indices.length, (i) => i)),
          reason: 'Words should be presented in order without skipping');

      scheduler.dispose();
    });

    test('setWpm preserves current position', () async {
      final scheduler = PlaybackScheduler(wpm: 300);

      scheduler.start(words: ['one', 'two', 'three']);
      await Future.delayed(const Duration(milliseconds: 250));

      final indexBeforeChange = scheduler.currentIndex;
      scheduler.setWpm(600);

      expect(scheduler.currentIndex, equals(indexBeforeChange),
          reason: 'WPM change should not move position');

      scheduler.stop();
      scheduler.dispose();
    });

    test('faster WPM produces shorter durations', () async {
      final slowScheduler = PlaybackScheduler(wpm: 200);
      final fastScheduler = PlaybackScheduler(wpm: 600);

      final slowEvents = <TimingEvent>[];
      final fastEvents = <TimingEvent>[];

      final slowSub = slowScheduler.eventStream.listen(slowEvents.add);
      final fastSub = fastScheduler.eventStream.listen(fastEvents.add);

      // Use multiple words so we can compare event counts.
      final words = List.generate(20, (i) => 'word$i');
      slowScheduler.start(words: words);
      fastScheduler.start(words: words);

      await Future.delayed(const Duration(milliseconds: 500));
      slowScheduler.stop();
      fastScheduler.stop();
      await slowSub.cancel();
      await fastSub.cancel();

      expect(slowEvents.length, greaterThan(0));
      expect(fastEvents.length, greaterThan(slowEvents.length),
          reason: 'Faster WPM should present more words in same time');

      // Check that durations are shorter at higher WPM.
      expect(fastEvents[0].expectedDurationMs,
          lessThan(slowEvents[0].expectedDurationMs));

      slowScheduler.dispose();
      fastScheduler.dispose();
    });
  });

  group('PlaybackScheduler - Pause/Resume accuracy', () {
    test('pause preserves remaining presentation time', () async {
      final scheduler = PlaybackScheduler(wpm: 300);

      final events = <TimingEvent>[];
      final sub = scheduler.eventStream.listen(events.add);

      scheduler.start(words: ['word']);
      
      // Let it play for a bit.
      await Future.delayed(const Duration(milliseconds: 100));
      scheduler.pause();

      final indexWhenPaused = scheduler.currentIndex;
      
      // Wait while paused.
      await Future.delayed(const Duration(milliseconds: 500));
      
      // Resume.
      scheduler.resume();
      await Future.delayed(const Duration(milliseconds: 500));
      scheduler.stop();
      await sub.cancel();

      // Should have continued from where it paused, not restarted.
      expect(events.any((e) => e.wordIndex >= indexWhenPaused), isTrue);

      scheduler.dispose();
    });

    test('resume does not restart current word', () async {
      final scheduler = PlaybackScheduler(wpm: 300);

      final events = <TimingEvent>[];
      final sub = scheduler.eventStream.listen(events.add);

      scheduler.start(words: ['continuous']);
      await Future.delayed(const Duration(milliseconds: 150));
      
      scheduler.pause();
      await Future.delayed(const Duration(milliseconds: 300));
      scheduler.resume();
      
      await Future.delayed(const Duration(milliseconds: 500));
      scheduler.stop();
      await sub.cancel();

      // The word 'continuous' should appear only once (not restarted).
      final continuousEvents = events.where((e) => e.word == 'continuous').length;
      expect(continuousEvents, equals(1),
          reason: 'Resume should not restart the current word');

      scheduler.dispose();
    });
  });

  group('PlaybackScheduler - Timing accuracy', () {
    test('punctuation pauses are preserved', () async {
      final scheduler = PlaybackScheduler(
        wpm: 300,
        pauseConfig: const PauseConfig(periodMultiplier: 2.0),
      );

      final events = <TimingEvent>[];
      final sub = scheduler.eventStream.listen(events.add);

      scheduler.start(words: ['end.', 'next']);
      await Future.delayed(const Duration(milliseconds: 1500));
      scheduler.stop();
      await sub.cancel();

      // Find the period word.
      final periodEvent = events.firstWhere(
        (e) => e.word == 'end.',
        orElse: () => throw StateError('No period word found'),
      );

      // Period should have longer duration than base (200ms * 2.0 = 400ms).
      expect(periodEvent.expectedDurationMs, greaterThanOrEqualTo(350));

      scheduler.dispose();
    });

    test('paragraph pauses are preserved', () async {
      final words = WordTokenizer.tokenize('First paragraph.\n\nSecond paragraph.');
      
      final scheduler = PlaybackScheduler(wpm: 300);

      final events = <TimingEvent>[];
      final sub = scheduler.eventStream.listen(events.add);

      scheduler.startWithTokenizedWords(words: words);
      await Future.delayed(const Duration(milliseconds: 2000));
      scheduler.stop();
      await sub.cancel();

      // Find paragraph start word.
      final paragraphStart = words.firstWhere(
        (w) => w.isParagraphStart,
        orElse: () => throw StateError('No paragraph start found'),
      );

      final paragraphEvent = events.firstWhere(
        (e) => e.word == paragraphStart.text,
        orElse: () => throw StateError('Paragraph word not presented'),
      );

      // Paragraph start should have longest pause (3.0x default).
      expect(paragraphEvent.expectedDurationMs, greaterThan(400));

      scheduler.dispose();
    });

    test('timing remains accurate at high WPM', () async {
      final scheduler = PlaybackScheduler(wpm: 1000); // Very fast!

      final events = <TimingEvent>[];
      final sub = scheduler.eventStream.listen(events.add);

      scheduler.start(words: List.generate(50, (i) => 'word$i'));
      
      await Future.delayed(const Duration(milliseconds: 1000));
      
      scheduler.stop();
      await sub.cancel();

      // At 1000 WPM, should present ~16-17 words per second.
      // Allow some tolerance for timer precision.
      expect(events.length, greaterThanOrEqualTo(10),
          reason: 'High WPM should present many words quickly');

      scheduler.dispose();
    });
  });

  group('PlaybackScheduler - State management', () {
    test('state transitions are correct', () {
      final scheduler = PlaybackScheduler(wpm: 300);

      expect(scheduler.state, equals(PlaybackState.stopped));

      scheduler.start(words: ['test']);
      expect(scheduler.state, equals(PlaybackState.playing));

      scheduler.pause();
      expect(scheduler.state, equals(PlaybackState.paused));

      scheduler.resume();
      expect(scheduler.state, equals(PlaybackState.playing));

      scheduler.stop();
      expect(scheduler.state, equals(PlaybackState.stopped));

      scheduler.dispose();
    });

    test('isPlaying and isPaused reflect state', () {
      final scheduler = PlaybackScheduler(wpm: 300);

      expect(scheduler.isPlaying, isFalse);
      expect(scheduler.isPaused, isFalse);

      scheduler.start(words: ['test']);
      expect(scheduler.isPlaying, isTrue);
      expect(scheduler.isPaused, isFalse);

      scheduler.pause();
      expect(scheduler.isPlaying, isFalse);
      expect(scheduler.isPaused, isTrue);

      scheduler.stop();
      expect(scheduler.isPlaying, isFalse);
      expect(scheduler.isPaused, isFalse);

      scheduler.dispose();
    });
  });

  group('PlaybackScheduler - Configuration updates', () {
    test('setPauseConfig updates mid-session', () async {
      final scheduler = PlaybackScheduler(wpm: 300);

      final events = <TimingEvent>[];
      final sub = scheduler.eventStream.listen(events.add);

      scheduler.start(words: ['comma', 'test']);
      await Future.delayed(const Duration(milliseconds: 300));

      // Change pause config.
      scheduler.setPauseConfig(const PauseConfig(commaMultiplier: 3.0));

      await Future.delayed(const Duration(milliseconds: 500));
      scheduler.stop();
      await sub.cancel();

      // Should complete without errors.
      expect(events.length, greaterThan(0));

      scheduler.dispose();
    });

    test('setTimingConfig updates complexity analyzer', () {
      final scheduler = PlaybackScheduler(wpm: 300);

      scheduler.setTimingConfig(const TimingConfig(enabled: false));
      expect(scheduler.complexityAnalyzer.config.enabled, isFalse);

      scheduler.setTimingConfig(const TimingConfig(enabled: true));
      expect(scheduler.complexityAnalyzer.config.enabled, isTrue);

      scheduler.dispose();
    });
  });

  group('PlaybackScheduler - Edge cases', () {
    test('handles empty word list', () {
      final scheduler = PlaybackScheduler(wpm: 300);
      
      scheduler.start(words: []);
      // Should not crash.
      
      expect(scheduler.wordCount, equals(0));
      
      scheduler.dispose();
    });

    test('handles single word', () async {
      final scheduler = PlaybackScheduler(wpm: 300);

      final events = <TimingEvent>[];
      final sub = scheduler.eventStream.listen(events.add);

      scheduler.start(words: ['single']);
      await Future.delayed(const Duration(milliseconds: 500));
      scheduler.stop();
      await sub.cancel();

      expect(events.length, equals(1));
      expect(events[0].word, equals('single'));

      scheduler.dispose();
    });

    test('nextWord at end does nothing', () {
      final scheduler = PlaybackScheduler(wpm: 300);
      scheduler.start(words: ['one']);

      final initialIndex = scheduler.currentIndex;
      scheduler.nextWord();

      expect(scheduler.currentIndex, equals(initialIndex),
          reason: 'Cannot go past last word');

      scheduler.stop();
      scheduler.dispose();
    });

    test('previousWord at start does nothing', () {
      final scheduler = PlaybackScheduler(wpm: 300);
      scheduler.start(words: ['one']);

      expect(scheduler.currentIndex, equals(0));
      scheduler.previousWord();

      expect(scheduler.currentIndex, equals(0),
          reason: 'Cannot go before first word');

      scheduler.stop();
      scheduler.dispose();
    });
  });
}
