import 'package:flutter_test/flutter_test.dart';

import 'package:rsvp_reader/core/services/word_tokenizer.dart';

void main() {
  group('WordTokenizer', () {
    test('splits simple sentence into words', () {
      final result = WordTokenizer.tokenize('Hello world');
      expect(result.length, 2);
      expect(result[0].text, 'Hello');
      expect(result[1].text, 'world');
    });
    
    test('preserves punctuation attached to words', () {
      final result = WordTokenizer.tokenize('Hello, world!');
      expect(result[0].text, 'Hello,');
      expect(result[0].hasComma, true);
      expect(result[1].text, 'world!');
      expect(result[1].hasExclamation, true);
    });
    
    test('handles multiple spaces and newlines', () {
      final result = WordTokenizer.tokenize('Hello   world\n\nHow  are  you?');
      expect(result.length, 5);
    });
    
    test('marks paragraph boundaries', () {
      final result = WordTokenizer.tokenize('First para.\n\nSecond para.');
      expect(result[2].isParagraphStart, true);
    });
  });
}
