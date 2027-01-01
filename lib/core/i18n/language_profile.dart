import 'dart:ui' show TextDirection;

/// What a punctuation character does to the words around it.
enum Punctuation {
  comma,
  period,
  questionMark,
  exclamationMark,
  semicolon,
  colon,
  dash,

  /// Joins the following word, such as an opening quote or bracket.
  opening,

  /// Joins the preceding word, such as a closing quote or bracket.
  closing;

  bool get endsSentence =>
      this == period || this == questionMark || this == exclamationMark;

  /// Whether the reader should rest after a word ending in this.
  bool get pauses => this != dash && this != opening && this != closing;
}

/// Everything that varies between the languages of books.
///
/// Reading code asks the profile instead of testing for a language.
class LanguageProfile {
  const LanguageProfile({
    required this.locale,
    this.hasSpaces = true,
    this.direction = TextDirection.ltr,
    this.punctuation = _common,
    this.abbreviations = const {},
  });

  /// BCP-47 language tag, such as "en".
  final String locale;

  /// Whether words are separated by spaces. Text without them needs a
  /// dictionary to be split into words.
  final bool hasSpaces;

  final TextDirection direction;

  final Map<String, Punctuation> punctuation;

  /// Abbreviations that hardly ever end a sentence, such as the titles before
  /// a name. In lower case, without the full stop.
  final Set<String> abbreviations;

  static final _lowerCaseStart = RegExp(r'^[^\p{L}\p{N}]*\p{Ll}', unicode: true);
  static final _leadingMarks = RegExp(r'^[^\p{L}\p{N}]+', unicode: true);

  /// "J." or "J.R.R.", but not the English word "I".
  static final _initials = RegExp(r'^(?!I\.$)(\p{Lu}\.)+$', unicode: true);

  /// Whether a sentence ends between [word] and [next].
  ///
  /// This is a guess where a full stop has two meanings: "the U.S. Then" looks
  /// just like "J.R. Smith", and is taken for a name.
  bool endsSentence(String word, String next) {
    if (!(pauseAfter(word)?.endsSentence ?? false)) return false;
    // "Stop!" he cried.
    if (_lowerCaseStart.hasMatch(next)) return false;

    final bare = word.replaceFirst(_leadingMarks, '');
    if (!bare.endsWith('.')) return true;
    return !_initials.hasMatch(bare) &&
        !abbreviations
            .contains(bare.substring(0, bare.length - 1).toLowerCase());
  }

  /// The punctuation that decides how long to rest after [word].
  ///
  /// A sentence end counts even inside closing quotes, and before anything
  /// else in the run: `word.”` is a period, `word?!` a question mark.
  Punctuation? pauseAfter(String word) {
    Punctuation? result;
    for (final rune in word.runes.toList().reversed) {
      final character = String.fromCharCode(rune);
      // French sets marks off with a space: "Bonjour ! »".
      if (character.trim().isEmpty) continue;

      final mark = punctuation[character];
      if (mark == null) break;
      if (mark.pauses && (mark.endsSentence || !(result?.endsSentence ?? false))) {
        result = mark;
      }
    }
    return result;
  }

  static const english = LanguageProfile(
    locale: 'en',
    abbreviations: {
      'mr', 'mrs', 'ms', 'messrs', 'dr', 'prof', 'rev', 'fr', 'st', 'mt',
      'capt', 'col', 'gen', 'lt', 'sgt', 'maj', 'cmdr', 'gov', 'sen', 'rep',
      'hon',
    },
  );

  static const italian = LanguageProfile(
    locale: 'it',
    abbreviations: {
      'sig', 'sigg', 'dott', 'prof', 'avv', 'ing', 'on',
    },
  );

  static const portuguese = LanguageProfile(
    locale: 'pt',
    abbreviations: {
      'sr', 'sra', 'srta', 'dr', 'dra', 'prof', 'profa', 'sto', 'sta',
    },
  );

  static const french = LanguageProfile(
    locale: 'fr',
    punctuation: {
      ..._common,
      '«': Punctuation.opening,
      '»': Punctuation.closing,
    },
    abbreviations: {
      'mm', 'mme', 'mlle', 'mgr', 'dr', 'pr', 'st', 'ste',
    },
  );

  static const spanish = LanguageProfile(
    locale: 'es',
    punctuation: {
      ..._common,
      '¿': Punctuation.opening,
      '¡': Punctuation.opening,
      '«': Punctuation.opening,
      '»': Punctuation.closing,
    },
    abbreviations: {
      'sr', 'sra', 'srta', 'dr', 'dra', 'dña', 'prof', 'sto', 'sta', 'gral',
    },
  );

  static const german = LanguageProfile(
    locale: 'de',
    punctuation: {
      ..._shared,
      // German closes with the marks that English opens with.
      '„': Punctuation.opening,
      '“': Punctuation.closing,
      '‚': Punctuation.opening,
      '‘': Punctuation.closing,
      '’': Punctuation.closing,
      '»': Punctuation.opening,
      '«': Punctuation.closing,
    },
    abbreviations: {
      'hr', 'fr', 'frl', 'dr', 'prof', 'st', 'nr', 'z', 'bzw', 'ca', 'vgl',
    },
  );

  static const japanese = LanguageProfile(
    locale: 'ja',
    hasSpaces: false,
    punctuation: _fullWidth,
  );

  static const chinese = LanguageProfile(
    locale: 'zh',
    hasSpaces: false,
    punctuation: _fullWidth,
  );

  static const thai = LanguageProfile(locale: 'th', hasSpaces: false);

  static const arabic = LanguageProfile(
    locale: 'ar',
    direction: TextDirection.rtl,
    punctuation: {
      ..._common,
      '،': Punctuation.comma,
      '؛': Punctuation.semicolon,
      '؟': Punctuation.questionMark,
      '«': Punctuation.opening,
      '»': Punctuation.closing,
    },
  );

  static const hindi = LanguageProfile(
    locale: 'hi',
    punctuation: {
      ..._common,
      '।': Punctuation.period,
      '॥': Punctuation.period,
    },
  );

  static const _common = {
    ..._shared,
    '“': Punctuation.opening,
    '”': Punctuation.closing,
    '‘': Punctuation.opening,
    // Also the apostrophe, as in "dogs’".
    '’': Punctuation.closing,
  };

  static const _shared = {
    ',': Punctuation.comma,
    '.': Punctuation.period,
    '…': Punctuation.period,
    '?': Punctuation.questionMark,
    '!': Punctuation.exclamationMark,
    ';': Punctuation.semicolon,
    ':': Punctuation.colon,
    '—': Punctuation.dash,
    '–': Punctuation.dash,
    '"': Punctuation.closing,
    "'": Punctuation.closing,
    '(': Punctuation.opening,
    ')': Punctuation.closing,
    '[': Punctuation.opening,
    ']': Punctuation.closing,
  };

  static const _fullWidth = {
    ..._common,
    '，': Punctuation.comma,
    '、': Punctuation.comma,
    '。': Punctuation.period,
    '？': Punctuation.questionMark,
    '！': Punctuation.exclamationMark,
    '；': Punctuation.semicolon,
    '：': Punctuation.colon,
    '「': Punctuation.opening,
    '」': Punctuation.closing,
    '『': Punctuation.opening,
    '』': Punctuation.closing,
    '（': Punctuation.opening,
    '）': Punctuation.closing,
    '《': Punctuation.opening,
    '》': Punctuation.closing,
  };
}
