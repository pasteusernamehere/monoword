/// Represents a single tokenized word with punctuation information.
class TokenizedWord {
  const TokenizedWord({
    required this.text,
    required this.wordIndex,
    this.hasComma = false,
    this.hasPeriod = false,
    this.hasQuestionMark = false,
    this.hasExclamation = false,
    this.hasSemicolon = false,
    this.hasColon = false,
    this.isParagraphStart = false,
  });

  /// The word text including any attached punctuation
  final String text;

  /// Position of this word in the sequence (0-based)
  final int wordIndex;

  /// Whether this word has a comma
  final bool hasComma;

  /// Whether this word has a period
  final bool hasPeriod;

  /// Whether this word has a question mark
  final bool hasQuestionMark;

  /// Whether this word has an exclamation mark
  final bool hasExclamation;

  /// Whether this word has a semicolon
  final bool hasSemicolon;

  /// Whether this word has a colon
  final bool hasColon;

  /// Whether this word starts a new paragraph (preceded by double newline)
  final bool isParagraphStart;

  @override
  String toString() => 'TokenizedWord(text: $text, index: $wordIndex)';
}

/// Tokenizes text into individual words while preserving punctuation.
///
/// This is the first step in the RSVP reading pipeline. Words are split
/// on whitespace while keeping attached punctuation with their words.
class WordTokenizer {
  /// Tokenize a string into a list of [TokenizedWord] objects.
  ///
  /// - Splits on whitespace (spaces, tabs, newlines)
  /// - Preserves punctuation attached to words
  /// - Detects paragraph boundaries (double newlines)
  /// - Handles Unicode text correctly
  static List<TokenizedWord> tokenize(String text) {
    if (text.isEmpty) return [];

    final words = <TokenizedWord>[];

    // Split into lines to detect paragraph boundaries
    final lines = text.split('\n');
    int wordIndex = 0;
    bool previousLineEmpty = false;

    for (int lineIdx = 0; lineIdx < lines.length; lineIdx++) {
      final line = lines[lineIdx];

      // Only the first word after a blank line starts the paragraph; marking
      // the whole line would hold every word for the paragraph pause.
      bool isParagraphStart = previousLineEmpty && line.trim().isNotEmpty;

      // Split line by whitespace
      final parts = line.split(RegExp(r'\s+'));

      for (final part in parts) {
        if (part.isEmpty) continue;

        words.add(_createTokenizedWord(part, wordIndex++, isParagraphStart));
        isParagraphStart = false;
      }

      previousLineEmpty = line.trim().isEmpty;
    }

    return words;
  }

  /// Create a [TokenizedWord] from a text part, detecting punctuation.
  static TokenizedWord _createTokenizedWord(
    String text,
    int wordIndex,
    bool isParagraphStart,
  ) {
    return TokenizedWord(
      text: text,
      wordIndex: wordIndex,
      hasComma: text.contains(','),
      hasPeriod: text.contains('.'),
      hasQuestionMark: text.contains('?'),
      hasExclamation: text.contains('!'),
      hasSemicolon: text.contains(';'),
      hasColon: text.contains(':'),
      isParagraphStart: isParagraphStart,
    );
  }
}
