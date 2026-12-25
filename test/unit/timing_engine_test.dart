import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:rsvp_reader/core/services/timing_engine.dart';

void main() {
  group('TimingEngine', () {
    test('presents words at specified WPM', () async {
      final engine = TimingEngine(wpm: 300); // 200ms per word
      final events = <TimingEvent>[];
      
      engine.eventStream.listen(events.add);
      engine.start(words: ['word1', 'word2', 'word3']);
      
      await Future.delayed(Duration(milliseconds: 650));
      engine.stop();
      
      // Should have presented ~3 words in 600ms at 300 WPM
      expect(events.length, greaterThanOrEqualTo(2));
      expect(events.length, lessThanOrEqualTo(4));
    });
    
    test('pause and resume maintains position', () async {
      final engine = TimingEngine(wpm: 300);
      engine.start(words: ['a', 'b', 'c', 'd']);
      
      await Future.delayed(Duration(milliseconds: 250));
      engine.pause();
      
      final pausedIndex = engine.currentIndex;
      
      await Future.delayed(Duration(milliseconds: 500));
      expect(engine.currentIndex, pausedIndex); // No advancement while paused
      
      engine.resume();
      await Future.delayed(Duration(milliseconds: 250));
      expect(engine.currentIndex, greaterThan(pausedIndex));
    });
    
    test('WPM changes take effect at next word boundary', () async {
      final engine = TimingEngine(wpm: 300);
      engine.start(words: List.generate(10, (i) => 'word$i'));
      
      await Future.delayed(Duration(milliseconds: 200));
      engine.setWpm(600); // Double speed
      
      // Next word should use new timing
      final nextEvent = await engine.eventStream.first;
      expect(nextEvent.expectedDurationMs, lessThan(150));
    });
  });
}
