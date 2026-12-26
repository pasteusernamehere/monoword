import 'package:flutter_test/flutter_test.dart';

import 'package:rsvp_reader/core/models/pause_config.dart';
import 'package:rsvp_reader/core/services/word_tokenizer.dart';

void main() {
  group('Pause Multipliers', () {
    test('comma adds 50% extra duration', () {
      final config = PauseConfig.defaultConfig();
      final baseDuration = 200; // ms at 300 WPM

      final wordWithComma = TokenizedWord(
        text: 'word,',
        wordIndex: 0,
        hasComma: true,
      );
      final adjusted = config.applyMultiplier(baseDuration, wordWithComma);

      expect(adjusted, 300); // 200 * 1.5
    });

    test('period adds 100% extra duration', () {
      final config = PauseConfig.defaultConfig();
      final wordWithPeriod = TokenizedWord(
        text: 'end.',
        wordIndex: 0,
        hasPeriod: true,
      );
      final adjusted = config.applyMultiplier(200, wordWithPeriod);

      expect(adjusted, 400); // 200 * 2.0
    });

    test('paragraph break adds 200% extra duration', () {
      final config = PauseConfig.defaultConfig();
      final paraStart = TokenizedWord(
        text: 'New',
        wordIndex: 0,
        isParagraphStart: true,
      );
      final adjusted = config.applyMultiplier(200, paraStart);

      expect(adjusted, 600); // 200 * 3.0
    });

    test('multipliers are configurable', () {
      final custom = PauseConfig(
        commaMultiplier: 1.2,
        periodMultiplier: 1.5,
        paragraphMultiplier: 2.0,
      );

      final word = TokenizedWord(text: 'test,', wordIndex: 0, hasComma: true);
      expect(custom.applyMultiplier(200, word), 240);
    });
  });
}
