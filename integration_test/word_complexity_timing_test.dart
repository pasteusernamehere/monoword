import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'package:rsvp_reader/core/models/pause_config.dart';
import 'package:rsvp_reader/core/services/timing_engine.dart';
import 'package:rsvp_reader/core/services/word_complexity_analyzer.dart';
import 'package:rsvp_reader/core/storage/database.dart';

// ignore_for_file: avoid_print

/// UI automation tests proving word complexity timing works end-to-end.
///
/// Proves the full chain:
/// 1. TimingEngine with complexity timing enabled produces different
///    durations for simple vs complex words
/// 2. Complexity can be disabled via configuration
/// 3. Punctuation pauses are added on top (not multiplied by complexity)
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('word complexity affects presentation timing',
      (WidgetTester tester) async {
    print('\n=== WORD COMPLEXITY TIMING TEST ===');

    final db = AppDatabase.forTesting();

    // Build engine with complexity timing enabled.
    final engine = TimingEngine(
      wpm: 300,
      timingConfig: const TimingConfig(
        enabled: true,
        lengthThreshold: 5,
        lengthPenaltyPerChar: 0.1,
      ),
    );

    final events = <TimingEvent>[];
    final sub = engine.eventStream.listen(events.add);

    // Simple word vs complex word.
    final words = [
      'cat', // Simple: 3 chars, 1 syllable
      'antidisestablishmentarianism', // Complex: 29 chars, many syllables
    ];

    engine.start(words: words);

    await Future.delayed(const Duration(milliseconds: 2000));
    engine.stop();
    await sub.cancel();

    expect(events.length, equals(2));

    final simpleDuration = events[0].expectedDurationMs;
    final complexDuration = events[1].expectedDurationMs;

    print('Simple word "cat": ${simpleDuration}ms');
    print('Complex word "antidisestablishmentarianism": ${complexDuration}ms');

    expect(complexDuration, greaterThan(simpleDuration),
        reason: 'Complex word must get more presentation time');

    engine.dispose();
    await db.closeDatabase();

    print('\n=== WORD COMPLEXITY TIMING TEST PASSED ===');
  });

  testWidgets('complexity timing can be disabled',
      (WidgetTester tester) async {
    print('\n=== COMPLEXITY DISABLED TEST ===');

    final db = AppDatabase.forTesting();

    // Build engine with complexity timing disabled.
    final engine = TimingEngine(
      wpm: 300,
      timingConfig: const TimingConfig(enabled: false),
    );

    final events = <TimingEvent>[];
    final sub = engine.eventStream.listen(events.add);

    final words = ['cat', 'antidisestablishmentarianism'];
    engine.start(words: words);

    await Future.delayed(const Duration(milliseconds: 1500));
    engine.stop();
    await sub.cancel();

    expect(events.length, equals(2));

    // Both words should get the same base duration (200ms at 300 WPM).
    final simpleDuration = events[0].expectedDurationMs;
    final complexDuration = events[1].expectedDurationMs;

    print('Simple word "cat": ${simpleDuration}ms');
    print('Complex word: ${complexDuration}ms');

    expect(simpleDuration, equals(200));
    expect(complexDuration, equals(200),
        reason: 'With complexity disabled, all words get base duration');

    engine.dispose();
    await db.closeDatabase();

    print('\n=== COMPLEXITY DISABLED TEST PASSED ===');
  });

  testWidgets('punctuation pause not multiplied by complexity',
      (WidgetTester tester) async {
    print('\n=== PUNCTUATION + COMPLEXITY SEPARATION TEST ===');

    final db = AppDatabase.forTesting();

    final engine = TimingEngine(
      wpm: 300,
      timingConfig: const TimingConfig(
        enabled: true,
        maxComplexityMultiplier: 2.0,
      ),
      pauseConfig: const PauseConfig(periodMultiplier: 2.0),
    );

    final events = <TimingEvent>[];
    final sub = engine.eventStream.listen(events.add);

    // "end." has a period. At 300 WPM base = 200ms.
    // Period multiplier 2.0 -> pause = 200ms.
    // Complexity for "end" (3 chars) ~ 1.0.
    // Total should be ~400ms, NOT 200 * 2.0 * 2.0 = 800ms.
    engine.start(words: ['end.']);

    await Future.delayed(const Duration(milliseconds: 1500));
    engine.stop();
    await sub.cancel();

    expect(events.length, equals(1));
    final duration = events[0].expectedDurationMs;

    print('"end." duration: ${duration}ms');

    // Should be around 400ms (base + period pause), not 800ms.
    expect(duration, lessThan(600),
        reason: 'Punctuation must not be multiplied by complexity');
    expect(duration, greaterThanOrEqualTo(350),
        reason: 'Period pause should still apply');

    engine.dispose();
    await db.closeDatabase();

    print('\n=== PUNCTUATION + COMPLEXITY SEPARATION TEST PASSED ===');
  });

  testWidgets('numbers and currency get extra time',
      (WidgetTester tester) async {
    print('\n=== SPECIAL CONTENT TIMING TEST ===');

    final db = AppDatabase.forTesting();

    final engine = TimingEngine(wpm: 300);

    final events = <TimingEvent>[];
    final sub = engine.eventStream.listen(events.add);

    // Test various special content types.
    // Numbers get a 1.3x content-type multiplier, but short numbers may still
    // get less time than longer ordinary words due to syllable count.
    // Use a longer number to ensure it exceeds the ordinary word.
    final words = ['1234567890', r'$9999.99', 'cat'];
    engine.start(words: words);

    await Future.delayed(const Duration(milliseconds: 2000));
    engine.stop();
    await sub.cancel();

    expect(events.length, equals(3));

    final numberDuration = events[0].expectedDurationMs;
    final currencyDuration = events[1].expectedDurationMs;
    final ordinaryDuration = events[2].expectedDurationMs;

    print('Number "1234567890": ${numberDuration}ms');
    print('Currency "\$9999.99": ${currencyDuration}ms');
    print('Ordinary "cat": ${ordinaryDuration}ms');

    // Numbers and currency should get content-type multiplier on top of length.
    expect(numberDuration, greaterThan(ordinaryDuration),
        reason: 'Numbers need extra processing time');
    expect(currencyDuration, greaterThan(ordinaryDuration),
        reason: 'Currency expressions need extra time');

    engine.dispose();
    await db.closeDatabase();

    print('\n=== SPECIAL CONTENT TIMING TEST PASSED ===');
  });

  testWidgets('min/max duration limits respected',
      (WidgetTester tester) async {
    print('\n=== DURATION LIMITS TEST ===');

    final db = AppDatabase.forTesting();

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
    engine.start(words: ['antidisestablishmentarianism']);

    await Future.delayed(const Duration(milliseconds: 1000));
    engine.stop();
    await sub.cancel();

    expect(events.length, equals(1));
    final duration = events[0].expectedDurationMs;

    print('Long word at 1000 WPM: ${duration}ms');

    expect(duration, greaterThanOrEqualTo(80),
        reason: 'Must respect minDurationMs');
    expect(duration, lessThanOrEqualTo(300),
        reason: 'Must respect maxDurationMs');

    engine.dispose();
    await db.closeDatabase();

    print('\n=== DURATION LIMITS TEST PASSED ===');
  });
}
