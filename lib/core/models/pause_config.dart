import '../i18n/language_profile.dart';
import 'tokenized_word.dart';

/// How much longer than a plain word each kind of word is shown.
class PauseConfig {
  const PauseConfig({
    this.comma = 1.5,
    this.period = 2.0,
    this.questionMark = 2.0,
    this.exclamation = 2.0,
    this.semicolon = 1.75,
    this.colon = 1.5,
    this.paragraph = 3.0,
  });

  final double comma;
  final double period;
  final double questionMark;
  final double exclamation;
  final double semicolon;
  final double colon;

  /// Applies to the first word of a paragraph, instead of its punctuation.
  final double paragraph;

  PauseConfig copyWith({
    double? comma,
    double? period,
    double? questionMark,
    double? exclamation,
    double? semicolon,
    double? colon,
    double? paragraph,
  }) =>
      PauseConfig(
        comma: comma ?? this.comma,
        period: period ?? this.period,
        questionMark: questionMark ?? this.questionMark,
        exclamation: exclamation ?? this.exclamation,
        semicolon: semicolon ?? this.semicolon,
        colon: colon ?? this.colon,
        paragraph: paragraph ?? this.paragraph,
      );

  double multiplierFor(TokenizedWord word) {
    if (word.isParagraphStart) return paragraph;
    return switch (word.pause) {
      Punctuation.comma => comma,
      Punctuation.period => period,
      Punctuation.questionMark => questionMark,
      Punctuation.exclamationMark => exclamation,
      Punctuation.semicolon => semicolon,
      Punctuation.colon => colon,
      _ => 1,
    };
  }
}
