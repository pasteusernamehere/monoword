import 'package:icu_kit/icu_kit.dart';

import '../i18n/language_profile.dart';
import '../models/tokenized_word.dart';

/// Splits text into the words shown one after another.
abstract final class WordTokenizer {
  static final _paragraphBreak = RegExp(r'\n\s*\n');
  static final _spaces = RegExp(r'\s+');
  static final _segmenters = <String, IcuSegmenter>{};

  /// Splits [text] into words by the conventions of [language].
  ///
  /// Free-standing punctuation never becomes a word of its own: opening marks
  /// join the following word, all others the preceding one.
  static List<TokenizedWord> tokenize(
    String text, [
    LanguageProfile language = LanguageProfile.english,
  ]) {
    final words = <TokenizedWord>[];
    for (final paragraph in text.split(_paragraphBreak)) {
      final isFirstParagraph = words.isEmpty;
      final texts = _attach(paragraph, language);
      for (final (i, word) in texts.indexed) {
        words.add(
          TokenizedWord(
            word,
            pause: language.pauseAfter(word),
            isParagraphStart: i == 0 && !isFirstParagraph,
            isSentenceStart: i == 0 || language.endsSentence(texts[i - 1], word),
          ),
        );
      }
    }
    return words;
  }

  static Iterable<String> _split(String text, LanguageProfile language) {
    if (language.hasSpaces) return text.split(_spaces);
    return _segmenters
        .putIfAbsent(
          language.locale,
          () => IcuSegmenter.word(locale: language.locale),
        )
        .segments(text)
        .map((segment) => segment.text.trim());
  }

  static List<String> _attach(String paragraph, LanguageProfile language) {
    final separator = language.hasSpaces ? ' ' : '';
    final words = <String>[];
    var opening = '';

    for (final token in _split(paragraph, language)) {
      if (token.isEmpty) continue;

      final marks = [
        for (final rune in token.runes)
          language.punctuation[String.fromCharCode(rune)],
      ];
      if (marks.every((mark) => mark == Punctuation.opening)) {
        opening += token + separator;
      } else if (opening.isEmpty &&
          words.isNotEmpty &&
          marks.every((mark) => mark != null && mark != Punctuation.dash)) {
        words.last += separator + token;
      } else {
        words.add(opening + token);
        opening = '';
      }
    }

    if (opening.isNotEmpty) words.add(opening.trim());
    return words;
  }
}
