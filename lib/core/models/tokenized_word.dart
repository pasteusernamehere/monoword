import '../i18n/language_profile.dart';

/// One word as it is shown to the reader, with its punctuation attached.
class TokenizedWord {
  const TokenizedWord(
    this.text, {
    this.pause,
    this.isParagraphStart = false,
    this.isSentenceStart = false,
  });

  final String text;

  /// The punctuation to rest after, if any.
  final Punctuation? pause;

  /// Whether this is the first word after a paragraph break.
  final bool isParagraphStart;

  /// Whether a sentence starts here. Every paragraph starts one, even if the
  /// last had no end mark, as in a heading.
  final bool isSentenceStart;

  @override
  String toString() => 'TokenizedWord($text)';
}
