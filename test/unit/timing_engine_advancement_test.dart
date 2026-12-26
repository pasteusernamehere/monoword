import 'package:flutter_test/flutter_test.dart';

import 'package:rsvp_reader/core/services/timing_engine.dart';
import 'package:rsvp_reader/core/services/word_tokenizer.dart';

/// Test that validates the timing engine actually advances through words.
void main() {
  group('TimingEngine word advancement', () {
    test('emits events for each word in sequence', () async {
      final engine = TimingEngine(wpm: 600); // Fast for testing
      
      final words = [
        'Hello',
        'world',
        'this',
        'is',
        'a',
        'test',
      ];
      
      final tokenizedWords = WordTokenizer.tokenize(words.join(' '));
      
      final events = <TimingEvent>[];
      final subscription = engine.eventStream.listen((event) {
        events.add(event);
        // ignore: avoid_print
    // ignore: avoid_print
        print('Event ${events.length}: word="${event.word}", index=${event.wordIndex}');
      });
      
      engine.startWithTokenizedWords(words: tokenizedWords);
      
      // Wait for all words to be presented (6 words at 600 WPM = ~0.6 seconds)
      await Future.delayed(const Duration(milliseconds: 1000));
      
      engine.stop();
      await subscription.cancel();
      
      // ignore: avoid_print
    // ignore: avoid_print
      print('\nTotal events received: ${events.length}');
      // ignore: avoid_print
    // ignore: avoid_print
      print('Expected: ${words.length}');
      
      expect(events.length, equals(words.length), 
        reason: 'Should receive one event per word');
      
      // Verify each event has the correct word and index
      for (int i = 0; i < events.length; i++) {
        expect(events[i].wordIndex, equals(i), 
          reason: 'Event $i should have index $i');
        expect(events[i].word, equals(words[i]), 
          reason: 'Event $i should have word "${words[i]}"');
      }
    });

    test('handles punctuation correctly', () async {
      final engine = TimingEngine(wpm: 600);
      
      final text = 'Hello, world! This is a test.';
      final tokenizedWords = WordTokenizer.tokenize(text);
      
      // ignore: avoid_print
    // ignore: avoid_print
      print('\nTokenized words:');
      for (final word in tokenizedWords) {
        // ignore: avoid_print
    // ignore: avoid_print
        print('  "${word.text}" (index ${word.wordIndex})');
      }
      
      final events = <TimingEvent>[];
      final subscription = engine.eventStream.listen((event) {
        events.add(event);
      });
      
      engine.startWithTokenizedWords(words: tokenizedWords);
      
      await Future.delayed(const Duration(milliseconds: 1500));
      
      engine.stop();
      await subscription.cancel();
      
      // ignore: avoid_print
    // ignore: avoid_print
      print('\nEvents received: ${events.length}');
      for (final event in events) {
        // ignore: avoid_print
    // ignore: avoid_print
        print('  [${event.wordIndex}] "${event.word}"');
      }
      
      expect(events.length, equals(tokenizedWords.length));
      
      // Verify punctuation is preserved
      expect(events[0].word, contains(','), reason: 'First word should have comma');
      expect(events[1].word, contains('!'), reason: 'Second word should have exclamation');
    });

    test('respects WPM setting', () async {
      final engine = TimingEngine(wpm: 300); // 300 words per minute = 200ms per word
      
      final words = List.generate(10, (i) => 'word$i');
      final tokenizedWords = WordTokenizer.tokenize(words.join(' '));
      
      final startTime = DateTime.now();
      final events = <TimingEvent>[];
      final subscription = engine.eventStream.listen((event) {
        events.add(event);
      });
      
      engine.startWithTokenizedWords(words: tokenizedWords);
      
      // Wait for all 10 words (should take ~2 seconds at 300 WPM)
      await Future.delayed(const Duration(milliseconds: 2500));
      
      final endTime = DateTime.now();
      engine.stop();
      await subscription.cancel();
      
      final actualDuration = endTime.difference(startTime);
      // ignore: avoid_print
    // ignore: avoid_print
      print('\nActual duration: ${actualDuration.inMilliseconds}ms');
      // ignore: avoid_print
    // ignore: avoid_print
      print('Expected: ~2000ms (10 words at 300 WPM)');
      // ignore: avoid_print
    // ignore: avoid_print
      print('Events received: ${events.length}');
      
      expect(events.length, equals(10));
      
      // Duration should be roughly 2 seconds (allowing for some variance)
      expect(actualDuration.inMilliseconds, greaterThan(1500));
      expect(actualDuration.inMilliseconds, lessThan(3000));
    });
  });

  group('WordTokenizer', () {
    test('preserves casing and punctuation', () {
      final text = 'Alice was beginning to get very tired. "What is a rabbit?" she asked.';
      final tokens = WordTokenizer.tokenize(text);
      
      // ignore: avoid_print
    // ignore: avoid_print
      print('\nTokenized words:');
      for (final token in tokens) {
        // ignore: avoid_print
    // ignore: avoid_print
        print('  "${token.text}"');
      }
      
      expect(tokens.length, greaterThan(5));
      
      // Check that casing is preserved
      expect(tokens[0].text, equals('Alice'), reason: 'Should preserve capital A');
      expect(tokens.any((t) => t.text.contains('What')), isTrue);
      expect(tokens.any((t) => t.text.contains('?')), isTrue);
    });

    test('handles multiple spaces and newlines', () {
      final text = 'Hello    world\n\nThis   is   a   test.';
      final tokens = WordTokenizer.tokenize(text);
      
      // ignore: avoid_print
    // ignore: avoid_print
      print('\nTokenized words (with extra spaces/newlines):');
      for (final token in tokens) {
        // ignore: avoid_print
    // ignore: avoid_print
        print('  "${token.text}"');
      }
      
      // Should not have empty tokens
      expect(tokens.every((t) => t.text.isNotEmpty), isTrue);
      expect(tokens.length, equals(6)); // Hello, world, This, is, a, test.
    });
  });
}