import 'package:flutter_test/flutter_test.dart';

import 'package:rsvp_reader/core/i18n/language_profile.dart';
import 'package:rsvp_reader/core/services/orp_calculator.dart';

/// Phase 6: ORP calculation and presentation tests.
void main() {
  group('ORP Calculator - Basic functionality', () {
    test('calculates ORP for simple English words', () {
      // Short words (<=3 chars): center
      expect(OrpCalculator.calculate('cat'), equals(1));
      expect(OrpCalculator.calculate('the'), equals(1));
      
      // Medium words (4-5 chars): ~40% from left
      expect(OrpCalculator.calculate('word'), equals(2)); // 4 * 0.4 = 1.6 -> 2
      expect(OrpCalculator.calculate('hello'), equals(2)); // 5 * 0.4 = 2
      
      // Longer words: ~37-45% depending on length
      expect(OrpCalculator.calculate('computer'), greaterThanOrEqualTo(2));
    });

    test('handles empty word', () {
      expect(OrpCalculator.calculate(''), equals(0));
    });

    test('strips trailing punctuation before calculation', () {
      // "end." should compute ORP on "end" (3 chars -> center = 1)
      expect(OrpCalculator.calculate('end.'), equals(1));
      expect(OrpCalculator.calculate('word,'), equals(2));
      expect(OrpCalculator.calculate('say?'), equals(1)); // "say" = 3 chars
    });

    test('handles multiple trailing punctuation marks', () {
      expect(OrpCalculator.calculate('end...'), equals(1));
      expect(OrpCalculator.calculate('word!?'), equals(2));
    });
  });

  group('ORP Calculator - Unicode and grapheme clusters', () {
    test('handles accented characters as single clusters', () {
      // Decomposed "café" (e + combining acute) should be 4 clusters, not 5.
      final decomposed = 'cafe\u0301';
      final clusters = OrpCalculator.getGraphemeClusters(decomposed);
      expect(clusters.length, equals(4),
          reason: 'Combining mark should not create extra cluster');
    });

    test('handles precomposed accented characters', () {
      // Precomposed "café" is 4 code points.
      final precomposed = 'caf\u00E9';
      final clusters = OrpCalculator.getGraphemeClusters(precomposed);
      expect(clusters.length, equals(4));
    });

    test('handles CJK characters', () {
      // Each CJK character is one cluster.
      final japanese = '日本語';
      final clusters = OrpCalculator.getGraphemeClusters(japanese);
      expect(clusters.length, equals(3));
    });

    test('handles Arabic with diacritics', () {
      // Arabic with combining marks should group correctly.
      final arabic = 'مرحبا';
      final clusters = OrpCalculator.getGraphemeClusters(arabic);
      expect(clusters.length, equals(5)); // 5 Arabic letters
    });

    test('ORP calculation works with CJK scripts', () {
      final jaProfile = LanguageProfiles.japanese;
      
      // Short Japanese word: center
      final orp1 = OrpCalculator.calculateForProfile('日本', jaProfile);
      expect(orp1, equals(1)); // 2 chars -> center = 1
      
      // Longer Japanese text: center
      final orp2 = OrpCalculator.calculateForProfile('日本語です', jaProfile);
      expect(orp2, equals(2)); // 5 chars -> center = 2
    });

    test('ORP calculation works with Thai script', () {
      final thProfile = LanguageProfiles.thai;
      
      // Thai text should use centered strategy.
      final orp = OrpCalculator.calculateForProfile('สวัสดี', thProfile);
      expect(orp, greaterThanOrEqualTo(0));
    });
  });

  group('ORP Calculator - RTL support', () {
    test('Arabic profile uses Latin percentage strategy', () {
      final arProfile = LanguageProfiles.arabic;
      
      // Arabic should use latinPercentage (not centered).
      expect(arProfile.orpStrategy, equals(OrpStrategy.latinPercentage));
    });

    test('ORP calculation works for Arabic words', () {
      final arProfile = LanguageProfiles.arabic;
      
      // Arabic word should get ORP calculated.
      final orp = OrpCalculator.calculateForProfile('مرحبا', arProfile);
      expect(orp, greaterThanOrEqualTo(0));
      expect(orp, lessThan(5)); // Word has 5 letters
    });

    test('RTL text direction is detected from profile', () {
      expect(LanguageProfiles.arabic.isRtl, isTrue);
      expect(LanguageProfiles.english.isRtl, isFalse);
    });
  });

  group('ORP Calculator - Configuration', () {
    test('OrpConfig has sensible defaults', () {
      const config = OrpConfig();
      
      expect(config.strategy, equals(OrpStrategy.latinPercentage));
      expect(config.highlightEnabled, isTrue);
      expect(config.fontSize, equals(48.0));
      expect(config.alignment, equals(WordAlignment.center));
      expect(config.focalPosition, equals(0.4));
      expect(config.displayWidthFactor, equals(1.0));
    });

    test('calculateWithConfig respects strategy', () {
      const centeredConfig = OrpConfig(strategy: OrpStrategy.centered);
      
      // With centered strategy, ORP should be at center.
      final orp = OrpCalculator.calculateWithConfig('hello', centeredConfig);
      expect(orp, equals(2)); // 5 chars -> center = 2
    });

    test('calculateWithConfig handles empty word', () {
      const config = OrpConfig();
      expect(OrpCalculator.calculateWithConfig('', config), equals(0));
    });
  });

  group('ORP Calculator - Punctuation stripping', () {
    test('strips common Latin punctuation', () {
      expect(OrpCalculator.stripTrailingPunctuation('word.'), equals('word'));
      expect(OrpCalculator.stripTrailingPunctuation('word,'), equals('word'));
      expect(OrpCalculator.stripTrailingPunctuation('word?'), equals('word'));
      expect(OrpCalculator.stripTrailingPunctuation('word!'), equals('word'));
      expect(OrpCalculator.stripTrailingPunctuation('word;'), equals('word'));
      expect(OrpCalculator.stripTrailingPunctuation('word:'), equals('word'));
    });

    test('strips CJK punctuation', () {
      expect(OrpCalculator.stripTrailingPunctuation('日本。'), equals('日本'));
      expect(OrpCalculator.stripTrailingPunctuation('日本、'), equals('日本'));
      expect(OrpCalculator.stripTrailingPunctuation('日本？'), equals('日本'));
    });

    test('strips Arabic punctuation', () {
      expect(OrpCalculator.stripTrailingPunctuation('مرحبا،'), equals('مرحبا'));
      expect(OrpCalculator.stripTrailingPunctuation('مرحبا؟'), equals('مرحبا'));
    });

    test('strips Devanagari punctuation', () {
      expect(OrpCalculator.stripTrailingPunctuation('नमस्ते।'), equals('नमस्ते'));
      expect(OrpCalculator.stripTrailingPunctuation('नमस्ते॥'), equals('नमस्ते'));
    });

    test('does not strip punctuation from middle of word', () {
      expect(OrpCalculator.stripTrailingPunctuation("don't"), equals("don't"));
      expect(OrpCalculator.stripTrailingPunctuation('well-known'), equals('well-known'));
    });
  });

  group('ORP Calculator - Edge cases', () {
    test('handles single character word', () {
      expect(OrpCalculator.calculate('a'), equals(0));
      expect(OrpCalculator.calculate('I'), equals(0));
    });

    test('handles two character word', () {
      expect(OrpCalculator.calculate('is'), equals(1));
      expect(OrpCalculator.calculate('at'), equals(1));
    });

    test('handles very long words', () {
      final longWord = 'antidisestablishmentarianism';
      final orp = OrpCalculator.calculate(longWord);
      // Should be around 37% from left.
      expect(orp, greaterThanOrEqualTo(8));
      expect(orp, lessThan(12));
    });

    test('handles word with only punctuation', () {
      // After stripping, should be empty -> ORP = 0
      expect(OrpCalculator.calculate('...'), equals(0));
      expect(OrpCalculator.calculate('!?'), equals(0));
    });

    test('grapheme cluster counting is consistent', () {
      final text = 'café';
      final clusters1 = OrpCalculator.getGraphemeClusters(text);
      final clusters2 = OrpCalculator.getGraphemeClusters(text);
      expect(clusters1.length, equals(clusters2.length));
    });
  });

  group('ORP Calculator - Language profiles', () {
    test('English profile uses latinPercentage strategy', () {
      expect(LanguageProfiles.english.orpStrategy, 
          equals(OrpStrategy.latinPercentage));
    });

    test('Japanese profile uses centered strategy', () {
      expect(LanguageProfiles.japanese.orpStrategy, 
          equals(OrpStrategy.centered));
    });

    test('Chinese profile uses centered strategy', () {
      expect(LanguageProfiles.chinese.orpStrategy, 
          equals(OrpStrategy.centered));
    });

    test('Thai profile uses centered strategy', () {
      expect(LanguageProfiles.thai.orpStrategy, 
          equals(OrpStrategy.centered));
    });

    test('Arabic profile uses latinPercentage strategy', () {
      expect(LanguageProfiles.arabic.orpStrategy, 
          equals(OrpStrategy.latinPercentage));
    });
  });
}
