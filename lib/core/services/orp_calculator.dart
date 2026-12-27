import '../i18n/language_profile.dart';

/// Configuration for ORP (Optimal Recognition Point) calculation and display.
class OrpConfig {
  const OrpConfig({
    this.strategy = OrpStrategy.latinPercentage,
    this.highlightEnabled = true,
    this.highlightColor,
    this.fontFamily = 'System',
    this.fontSize = 48.0,
    this.alignment = WordAlignment.center,
    this.focalPosition = 0.4,
    this.displayWidthFactor = 1.0,
  });

  /// ORP placement strategy.
  final OrpStrategy strategy;

  /// Whether to highlight the ORP character.
  final bool highlightEnabled;

  /// Color for ORP highlighting (null = use theme primary).
  final int? highlightColor;

  /// Font family for word display.
  final String fontFamily;

  /// Font size in pixels.
  final double fontSize;

  /// Word alignment within the display area.
  final WordAlignment alignment;

  /// Focal position as a fraction from the left (0.0-1.0).
  /// Only used with [OrpStrategy.customPosition].
  final double focalPosition;

  /// Display width as a factor of available space (0.1-1.0).
  final double displayWidthFactor;

  /// Create a default configuration.
  factory OrpConfig.defaultConfig() => const OrpConfig();
}

/// Word alignment within the display area.
enum WordAlignment {
  /// Center the word horizontally.
  center,

  /// Align word so ORP is at a fixed position from left.
  orpFixed,

  /// Left-align the word.
  left,

  /// Right-align the word (for RTL languages).
  right,
}

/// Calculates the Optimal Recognition Point (ORP) for a word.
///
/// The ORP is the character position that remains fixed during RSVP reading,
/// allowing readers to focus on a single point on the screen while words change.
///
/// Supports:
/// - Unicode grapheme clusters (combining marks, accented characters)
/// - Right-to-left scripts (Arabic, Hebrew)
/// - Multiple placement strategies (Latin percentage, centered, custom)
/// - Punctuation-aware calculation (ignores trailing punctuation)
class OrpCalculator {
  /// Calculate the ORP character index for a given word using the default
  /// Latin-script strategy.
  static int calculate(String word) =>
      calculateForProfile(word, LanguageProfiles.english);

  /// Calculate the ORP character index for [word] under [profile]'s strategy.
  ///
  /// - [OrpStrategy.latinPercentage]: fixed percentage from the left edge
  ///   (existing RSVP heuristic).
  /// - [OrpStrategy.centered]: center of the token, appropriate for CJK and
  ///   Thai scripts where words are not read with a left-edge fixation.
  static int calculateForProfile(String word, LanguageProfile profile) {
    if (word.isEmpty) return 0;

    if (profile.orpStrategy == OrpStrategy.centered) {
      return _centeredOrp(word);
    }
    return _latinPercentageOrp(word);
  }

  /// Calculate ORP with explicit configuration.
  static int calculateWithConfig(String word, OrpConfig config) {
    if (word.isEmpty) return 0;

    switch (config.strategy) {
      case OrpStrategy.centered:
        return _centeredOrp(word);
      case OrpStrategy.latinPercentage:
        return _latinPercentageOrp(word);
    }
  }

  /// Center-based ORP for CJK/Thai scripts.
  ///
  /// Uses grapheme-aware centering so combining marks and full-width
  /// characters are not split mid-cluster.
  static int _centeredOrp(String word) {
    final cleanWord = _stripTrailingPunctuation(word);
    if (cleanWord.isEmpty) return 0;

    // Count grapheme clusters, not UTF-16 code units, so full-width and
    // combining characters are treated as single visual units.
    final clusters = _graphemeClusters(cleanWord);
    if (clusters.isEmpty) return 0;
    return clusters.length ~/ 2;
  }

  /// Latin-script percentage-based ORP (existing heuristic).
  static int _latinPercentageOrp(String word) {
    // Strip trailing punctuation for length calculation
    final cleanWord = _stripTrailingPunctuation(word);
    final length = cleanWord.length;

    if (length == 0) return 0;

    // Apply different strategies based on word length
    if (length <= 3) {
      // Short words: use center
      return length ~/ 2;
    } else if (length <= 5) {
      // Short-medium words: approximately 40% from left
      return (length * 0.4).round();
    } else if (length <= 7) {
      // Medium words: slightly more than center
      return ((length * 0.45)).round();
    } else if (length <= 9) {
      // Longer words: approximately 38% from left
      return (length * 0.38).round();
    } else {
      // Long words: approximately 37% from left
      return (length * 0.37).round();
    }
  }

  /// Split [text] into grapheme clusters using Unicode rules.
  ///
  /// A cluster is a base character followed by any combining marks /
  /// variation selectors / ZWJ sequences. This avoids splitting accented
  /// characters (e.g. decomposed "e" + U+0301) or emoji sequences.
  static List<String> _graphemeClusters(String text) {
    final clusters = <String>[];
    final runes = text.runes.toList();
    if (runes.isEmpty) return clusters;

    final buffer = StringBuffer();
    bool inCluster = false;

    for (final rune in runes) {
      if (_isClusterContinuation(rune)) {
        // Combining mark, variation selector, or ZWJ-joined: extends the
        // current cluster.
        buffer.writeCharCode(rune);
      } else {
        if (inCluster) clusters.add(buffer.toString());
        buffer.clear();
        buffer.writeCharCode(rune);
        inCluster = true;
      }
    }
    if (inCluster) clusters.add(buffer.toString());

    return clusters;
  }

  /// Whether [rune] continues the current grapheme cluster.
  ///
  /// Covers combining diacritical marks (Latin, Greek, Cyrillic, Hebrew,
  /// Arabic), variation selectors, and zero-width joiners.
  static bool _isClusterContinuation(int rune) {
    // Combining Diacritical Marks
    if (rune >= 0x0300 && rune <= 0x036F) return true;
    // Combining Diacritical Marks Extended / Supplement
    if (rune >= 0x1AB0 && rune <= 0x1AFF) return true;
    if (rune >= 0x1DC0 && rune <= 0x1DFF) return true;
    // Hebrew points (niqqud) and cantillation
    if (rune >= 0x0591 && rune <= 0x05BD) return true;
    if (rune >= 0x05BF && rune <= 0x05BF) return true;
    if (rune >= 0x05C1 && rune <= 0x05C2) return true;
    if (rune >= 0x05C4 && rune <= 0x05C5) return true;
    if (rune >= 0x05C7 && rune <= 0x05CD) return true;
    // Arabic combining marks: fathatan..sukun range and shadda etc.
    if (rune >= 0x064B && rune <= 0x065F) return true;
    if (rune >= 0x0670 && rune <= 0x0670) return true; // superscript alef
    if (rune >= 0x06D6 && rune <= 0x06ED) return true; // Quran annotations
    // Devanagari combining signs (matras, anusvara, visarga, candrabindu)
    if (rune >= 0x093C && rune <= 0x094F) return true;
    // Thai: no combining marks in common use, but sara am etc. are spacing.
    // Variation selectors
    if (rune >= 0xFE00 && rune <= 0xFE0F) return true;
    if (rune >= 0xE0100 && rune <= 0xE01EF) return true;
    // Zero-width joiner / non-joiner
    if (rune == 0x200D || rune == 0x200C) return true;
    return false;
  }

  /// Strip trailing punctuation from a word.
  ///
  /// Removes common punctuation marks from the end of the word
  /// to ensure ORP calculation is based on the actual word length.
  /// Includes CJK and Arabic punctuation so sentence-enders do not shift
  /// the ORP position.
  static String _stripTrailingPunctuation(String word) {
    const punctuation = '.,!?;:\'"-)]}'
        '\u3002\u3001\uFF1F\uFF01' // 。、？！ CJK sentence-enders
        '\u060C\u061B\u061F' // ،؛؟ Arabic punctuation
        '\u0964\u0965' // ।॥ danda / double danda
        '\u2026'; // … ellipsis
    int endIndex = word.length;

    // Remove trailing punctuation characters (code-unit based, safe for
    // BMP punctuation which is what all of the above are).
    while (endIndex > 0 && punctuation.contains(word[endIndex - 1])) {
      endIndex--;
    }

    return word.substring(0, endIndex);
  }

  /// Get the grapheme clusters for a word (public API for testing).
  static List<String> getGraphemeClusters(String text) => _graphemeClusters(text);

  /// Strip trailing punctuation (public API for testing).
  static String stripTrailingPunctuation(String word) => _stripTrailingPunctuation(word);
}
