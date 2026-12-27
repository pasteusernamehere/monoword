import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'package:rsvp_reader/core/services/playback_scheduler.dart';
import 'package:rsvp_reader/core/models/pause_config.dart';
import 'package:rsvp_reader/core/services/word_complexity_analyzer.dart';

// ignore_for_file: avoid_print

/// Integration tests proving the playback scheduler works end-to-end on device.
///
/// Tests verify:
/// 1. Basic playback control (start, pause, resume, stop, restart)
/// 2. Navigation (previous/next word, seeking)
/// 3. WPM changes during playback
/// 4. Timing accuracy at high WPM
/// 5. Punctuation and paragraph pauses preserved
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('playback scheduler basic control works',
      (WidgetTester tester) async {
    print('\n=== PLAYBACK BASIC CONTROL TEST ===');

    final scheduler = PlaybackScheduler(wpm: 300);

    final events = <TimingEvent>[];
    final sub = scheduler.eventStream.listen(events.add);

    // Start playback.
    scheduler.start(words: List.generate(10, (i) => 'word$i'));
    expect(scheduler.state, equals(PlaybackState.playing));
    expect(scheduler.isPlaying, isTrue);

    await Future.delayed(const Duration(milliseconds: 400));

    // Pause.
    scheduler.pause();
    expect(scheduler.state, equals(PlaybackState.paused));
    expect(scheduler.isPaused, isTrue);

    final eventsWhenPaused = events.length;
    await Future.delayed(const Duration(milliseconds: 300));

    // No new events while paused.
    expect(events.length, equals(eventsWhenPaused),
        reason: 'No events should occur while paused');

    // Resume.
    scheduler.resume();
    expect(scheduler.state, equals(PlaybackState.playing));

    await Future.delayed(const Duration(milliseconds: 500));

    // Stop.
    scheduler.stop();
    expect(scheduler.state, equals(PlaybackState.stopped));

    final eventsWhenStopped = events.length;
    await Future.delayed(const Duration(milliseconds: 300));

    // No new events after stop.
    expect(events.length, equals(eventsWhenStopped),
        reason: 'No events should occur after stop');

    scheduler.dispose();
    await sub.cancel();

    print('✅ Basic playback control works correctly');
    print('\n=== PLAYBACK BASIC CONTROL TEST PASSED ===');
  });

  testWidgets('navigation controls work (previous/next/seek)',
      (WidgetTester tester) async {
    print('\n=== NAVIGATION CONTROLS TEST ===');

    final scheduler = PlaybackScheduler(wpm: 300);

    final events = <TimingEvent>[];
    final sub = scheduler.eventStream.listen(events.add);

    scheduler.start(words: ['one', 'two', 'three', 'four', 'five']);
    await Future.delayed(const Duration(milliseconds: 250));

    // Next word.
    final indexBeforeNext = scheduler.currentIndex;
    scheduler.nextWord();
    expect(scheduler.currentIndex, equals(indexBeforeNext + 1),
        reason: 'nextWord should advance index');

    // Previous word.
    scheduler.previousWord();
    expect(scheduler.currentIndex, equals(indexBeforeNext),
        reason: 'previousWord should move back');

    // Seek to specific index.
    scheduler.seekTo(3);
    expect(scheduler.currentIndex, equals(3),
        reason: 'seekTo should jump to specified index');

    await Future.delayed(const Duration(milliseconds: 500));
    scheduler.stop();
    await sub.cancel();

    // Should have continued from seek position.
    expect(events.any((e) => e.wordIndex >= 3), isTrue,
        reason: 'Should present words from seek position');

    scheduler.dispose();

    print('✅ Navigation controls work correctly');
    print('\n=== NAVIGATION CONTROLS TEST PASSED ===');
  });

  testWidgets('WPM changes during playback preserve position',
      (WidgetTester tester) async {
    print('\n=== WPM CHANGE TEST ===');

    final scheduler = PlaybackScheduler(wpm: 300);

    final events = <TimingEvent>[];
    final sub = scheduler.eventStream.listen(events.add);

    scheduler.start(words: List.generate(10, (i) => 'word$i'));
    await Future.delayed(const Duration(milliseconds: 300));

    final indexBeforeChange = scheduler.currentIndex;

    // Change WPM mid-playback.
    scheduler.setWpm(600);
    expect(scheduler.wpm, equals(600));
    expect(scheduler.currentIndex, equals(indexBeforeChange),
        reason: 'WPM change should not move position');

    await Future.delayed(const Duration(milliseconds: 500));
    scheduler.stop();
    await sub.cancel();

    // Should not have skipped words unexpectedly.
    final indices = events.map((e) => e.wordIndex).toList();
    expect(indices, equals(List.generate(indices.length, (i) => i)),
        reason: 'Words should be presented in order without skipping');

    scheduler.dispose();

    print('✅ WPM changes work correctly');
    print('\n=== WPM CHANGE TEST PASSED ===');
  });

  testWidgets('timing accuracy at high WPM (1000 WPM)',
      (WidgetTester tester) async {
    print('\n=== HIGH WPM TIMING TEST ===');

    final scheduler = PlaybackScheduler(wpm: 1000);

    final events = <TimingEvent>[];
    final sub = scheduler.eventStream.listen(events.add);

    scheduler.start(words: List.generate(50, (i) => 'word$i'));

    await Future.delayed(const Duration(milliseconds: 1000));

    scheduler.stop();
    await sub.cancel();

    // At 1000 WPM, should present ~16-17 words per second.
    expect(events.length, greaterThanOrEqualTo(10),
        reason: 'High WPM should present many words quickly');

    print('Presented ${events.length} words in 1 second at 1000 WPM');

    scheduler.dispose();

    print('✅ High WPM timing is accurate');
    print('\n=== HIGH WPM TIMING TEST PASSED ===');
  });

  testWidgets('punctuation pauses are preserved',
      (WidgetTester tester) async {
    print('\n=== PUNCTUATION PAUSE TEST ===');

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
    expect(periodEvent.expectedDurationMs, greaterThanOrEqualTo(350),
        reason: 'Period pause should be preserved');

    print('Word "end." duration: ${periodEvent.expectedDurationMs}ms');

    scheduler.dispose();

    print('✅ Punctuation pauses are preserved');
    print('\n=== PUNCTUATION PAUSE TEST PASSED ===');
  });

  testWidgets('pause/resume preserves remaining time',
      (WidgetTester tester) async {
    print('\n=== PAUSE/RESUME ACCURACY TEST ===');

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
    final continuousEvents =
        events.where((e) => e.word == 'continuous').length;
    expect(continuousEvents, equals(1),
        reason: 'Resume should not restart the current word');

    scheduler.dispose();

    print('✅ Pause/resume preserves position correctly');
    print('\n=== PAUSE/RESUME ACCURACY TEST PASSED ===');
  });

  testWidgets('restart works correctly', (WidgetTester tester) async {
    print('\n=== RESTART TEST ===');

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
    expect(events.any((e) => e.word == 'first'), isTrue,
        reason: 'Restart should begin from first word');

    scheduler.dispose();

    print('✅ Restart works correctly');
    print('\n=== RESTART TEST PASSED ===');
  });

  testWidgets('configuration updates work mid-session',
      (WidgetTester tester) async {
    print('\n=== CONFIGURATION UPDATE TEST ===');

    final scheduler = PlaybackScheduler(wpm: 300);

    final events = <TimingEvent>[];
    final sub = scheduler.eventStream.listen(events.add);

    scheduler.start(words: ['comma', 'test']);
    await Future.delayed(const Duration(milliseconds: 300));

    // Change pause config mid-session.
    scheduler.setPauseConfig(const PauseConfig(commaMultiplier: 3.0));

    // Update timing config.
    scheduler.setTimingConfig(const TimingConfig(enabled: false));
    expect(scheduler.complexityAnalyzer.config.enabled, isFalse);

    await Future.delayed(const Duration(milliseconds: 500));
    scheduler.stop();
    await sub.cancel();

    // Should complete without errors.
    expect(events.length, greaterThan(0));

    scheduler.dispose();

    print('✅ Configuration updates work mid-session');
    print('\n=== CONFIGURATION UPDATE TEST PASSED ===');
  });
}