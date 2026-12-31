import 'package:flutter_test/flutter_test.dart';
import 'package:monoword/core/services/word_complexity.dart';

void main() {
  test('short and common words take no extra time', () {
    for (final word in ['cat', 'the', 'people', 'I', '', '—', '...']) {
      expect(wordComplexity(word), 1, reason: word);
    }
  });

  test('time grows with syllables', () {
    expect(wordComplexity('garden'), closeTo(1.12, 0.001));
    expect(
      wordComplexity('extraordinarily'),
      greaterThan(wordComplexity('ordinary')),
    );
    // The final e is silent, but not in a word such as "coffee".
    expect(wordComplexity('stone'), 1);
    expect(wordComplexity('coffee'), greaterThan(1));
  });

  test('time never exceeds two and a half words', () {
    expect(wordComplexity('https://example.com/${'banana' * 9}'), 2.5);
  });

  test('numbers, dates and the like take longer', () {
    const expected = {
      '42': 1.3,
      '-5': 1.3,
      '1,000,000': 1.3,
      '3.14': 1.3,
      '50%': 1.3,
      '10:30': 1.4,
      r'$5.99': 1.4,
      '€100': 1.4,
      '2024-01-15': 1.5,
      '15/01/2024': 1.5,
      'NSW': 1.2,
      'Mr.': 1.1,
    };
    expected.forEach((word, multiplier) {
      expect(
        wordComplexity(word),
        closeTo(multiplier, 0.03),
        reason: word,
      );
    });
    expect(wordComplexity('www.example.org'), greaterThan(1.6));
    expect(wordComplexity('me@example.com'), greaterThan(1.6));
  });

  test('punctuation around a word changes nothing', () {
    expect(wordComplexity('“the'), 1);
    expect(wordComplexity('people,'), 1);
    for (final word in ['50%', 'NASA', '1999', 'extraordinarily']) {
      expect(wordComplexity('($word),'), wordComplexity(word), reason: word);
    }
  });

  test('each Chinese, Japanese or Thai character counts as a syllable', () {
    expect(wordComplexity('世'), 1);
    expect(wordComplexity('世界'), closeTo(1.12, 0.001));
  });
}
