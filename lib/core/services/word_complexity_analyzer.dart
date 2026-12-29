/// Word complexity analysis for adaptive RSVP presentation timing.
///
/// Analyzes words to determine how much additional presentation time they
/// need beyond the base interval. Complexity is determined by multiple
/// factors (length, syllables, special content types) — never character
/// count alone.
library;

/// Classification of a word's content type.
enum WordContentType {
  /// Ordinary alphabetic word.
  normal,

  /// A number: integer, decimal, or with separators (1,234 / 3.14).
  number,

  /// A date expression (2024-01-15, January 15, 15/01/2024).
  date,

  /// A time expression (10:30, 3:45 PM, 14:30).
  time,

  /// A currency expression ($5.99, €100, £50).
  currency,

  /// A percentage (50%, 3.5%).
  percentage,

  /// An acronym or initialism (NASA, FBI, HTML).
  acronym,

  /// A URL or email address.
  url,

  /// An abbreviation with period (Dr., etc., Mr.).
  abbreviation,
}

/// Result of analyzing a single word's complexity.
class WordComplexity {
  const WordComplexity({
    required this.word,
    required this.contentType,
    required this.lengthFactor,
    required this.syllableCount,
    required this.complexityMultiplier,
    required this.isCommonWord,
  });

  /// The analyzed word.
  final String word;

  /// What type of content this word is.
  final WordContentType contentType;

  /// Factor derived from word length (0.0 to 1.0+, capped).
  final double lengthFactor;

  /// Estimated syllable count (language-aware where supported).
  final int syllableCount;

  /// Final complexity multiplier applied to the base interval.
  /// Always >= 1.0. Capped at [TimingConfig.maxComplexityMultiplier].
  final double complexityMultiplier;

  /// Whether this word is in the common-word set (reduces penalty).
  final bool isCommonWord;

  @override
  String toString() =>
      'WordComplexity($word: type=$contentType, syllables=$syllableCount, '
      'multiplier=${complexityMultiplier.toStringAsFixed(2)})';
}

/// Configuration for complexity-based timing adjustments.
class TimingConfig {
  const TimingConfig({
    this.enabled = true,
    this.lengthThreshold = 7,
    this.lengthPenaltyPerChar = 0.08,
    this.syllableBonusPerSyllable = 0.12,
    this.numberMultiplier = 1.3,
    this.dateMultiplier = 1.5,
    this.timeMultiplier = 1.4,
    this.currencyMultiplier = 1.4,
    this.percentageMultiplier = 1.3,
    this.acronymMultiplier = 1.2,
    this.urlMultiplier = 1.6,
    this.abbreviationMultiplier = 1.1,
    this.commonWordReduction = 0.15,
    this.maxComplexityMultiplier = 2.5,
    this.minDurationMs = 80,
    this.maxDurationMs = 2000,
  });

  /// Whether complexity-based timing is enabled at all.
  final bool enabled;

  /// Word length (in characters) beyond which length penalty starts.
  final int lengthThreshold;

  /// Additional multiplier per character beyond [lengthThreshold].
  final double lengthPenaltyPerChar;

  /// Additional multiplier per syllable beyond the first.
  final double syllableBonusPerSyllable;

  /// Multiplier for numeric content (123, 3.14, 1,000,000).
  final double numberMultiplier;

  /// Multiplier for date expressions.
  final double dateMultiplier;

  /// Multiplier for time expressions.
  final double timeMultiplier;

  /// Multiplier for currency expressions.
  final double currencyMultiplier;

  /// Multiplier for percentages.
  final double percentageMultiplier;

  /// Multiplier for acronyms/initialisms.
  final double acronymMultiplier;

  /// Multiplier for URLs and email addresses.
  final double urlMultiplier;

  /// Multiplier for abbreviations (Dr., etc.).
  final double abbreviationMultiplier;

  /// Reduction applied when a word is in the common-word set.
  final double commonWordReduction;

  /// Hard cap on the complexity multiplier (prevents excessive penalties).
  final double maxComplexityMultiplier;

  /// Minimum presentation duration in milliseconds.
  final int minDurationMs;

  /// Maximum presentation duration in milliseconds.
  final int maxDurationMs;

  /// Default configuration.
  static const TimingConfig defaultConfig = TimingConfig();
}

/// Analyzes word complexity for adaptive presentation timing.
///
/// Uses multiple signals — length, syllable count, content type, and a
/// common-word set — to compute a complexity multiplier. The multiplier is
/// applied to the base interval BEFORE punctuation pauses are added, so
/// punctuation timing is never multiplied by word complexity.
class WordComplexityAnalyzer {
  const WordComplexityAnalyzer({this.config = TimingConfig.defaultConfig});

  final TimingConfig config;

  /// Common English words that should receive minimal extra time.
  /// Based on high-frequency vocabulary from standard corpora.
  static const Set<String> _commonWords = {
    'the', 'be', 'to', 'of', 'and', 'a', 'in', 'that', 'have', 'i',
    'it', 'for', 'not', 'on', 'with', 'he', 'as', 'you', 'do', 'at',
    'this', 'but', 'his', 'by', 'from', 'they', 'we', 'say', 'her',
    'she', 'or', 'an', 'will', 'my', 'one', 'all', 'would', 'there',
    'their', 'what', 'so', 'up', 'out', 'if', 'about', 'who', 'get',
    'which', 'go', 'me', 'when', 'make', 'can', 'like', 'time', 'no',
    'just', 'him', 'know', 'take', 'people', 'into', 'year', 'your',
    'good', 'some', 'could', 'them', 'see', 'other', 'than', 'then',
    'now', 'look', 'only', 'come', 'its', 'over', 'think', 'also',
    'back', 'after', 'use', 'two', 'how', 'our', 'work', 'first',
    'well', 'way', 'even', 'new', 'want', 'because', 'any', 'these',
    'give', 'day', 'most', 'us', 'is', 'are', 'was', 'were', 'been',
    'has', 'had', 'did', 'does', 'said', 'done', 'got', 'may', 'might',
    'must', 'shall', 'should', 'each', 'every', 'both', 'few', 'more',
    'much', 'many', 'such', 'own', 'same', 'too', 'very',
  };

  /// Analyze a word and return its complexity assessment.
  WordComplexity analyze(String word, {String locale = 'en'}) {
    if (word.isEmpty) {
      return const WordComplexity(
        word: '',
        contentType: WordContentType.normal,
        lengthFactor: 0.0,
        syllableCount: 0,
        complexityMultiplier: 1.0,
        isCommonWord: true,
      );
    }

    final contentType = _classifyContent(word);
    final isCommon = _isCommonWord(word);
    final syllables = _estimateSyllables(word, locale);
    final lengthFactor = _computeLengthFactor(word);

    // Start with 1.0 (no extra time).
    double multiplier = 1.0;

    // Apply content-type multiplier.
    multiplier *= _contentTypeMultiplier(contentType);

    // Apply length penalty (beyond threshold).
    if (lengthFactor > 0) {
      multiplier += lengthFactor * config.lengthPenaltyPerChar;
    }

    // Apply syllable bonus (beyond first syllable).
    if (syllables > 1) {
      multiplier += (syllables - 1) * config.syllableBonusPerSyllable;
    }

    // Common words get a reduction (they need less extra time).
    if (isCommon) {
      multiplier -= config.commonWordReduction;
    }

    // Clamp to [1.0, maxComplexityMultiplier].
    multiplier = multiplier.clamp(1.0, config.maxComplexityMultiplier);

    return WordComplexity(
      word: word,
      contentType: contentType,
      lengthFactor: lengthFactor,
      syllableCount: syllables,
      complexityMultiplier: multiplier,
      isCommonWord: isCommon,
    );
  }

  /// Compute the final presentation duration for a word.
  ///
  /// Formula: duration = baseInterval × complexityMultiplier, clamped to
  /// [minDurationMs, maxDurationMs]. Punctuation pauses are NOT included
  /// here — they are added separately by the engine so they are never
  /// multiplied by word complexity.
  int computeDuration(String word, int baseIntervalMs, {String locale = 'en'}) {
    if (!config.enabled) return baseIntervalMs;

    final complexity = analyze(word, locale: locale);
    final duration = (baseIntervalMs * complexity.complexityMultiplier).round();
    return duration.clamp(config.minDurationMs, config.maxDurationMs);
  }

  /// Classify the content type of a word.
  WordContentType _classifyContent(String word) {
    // URL or email
    if (_isUrl(word)) return WordContentType.url;

    // Currency: $5.99, €100, £50, ¥1000
    if (_isCurrency(word)) return WordContentType.currency;

    // Percentage: 50%, 3.5%
    if (_isPercentage(word)) return WordContentType.percentage;

    // Time: 10:30, 3:45 PM, 14:30
    if (_isTime(word)) return WordContentType.time;

    // Date: 2024-01-15, 15/01/2024, January 15
    if (_isDate(word)) return WordContentType.date;

    // Number: 123, 3.14, 1,000,000, -5, +5
    if (_isNumber(word)) return WordContentType.number;

    // Acronym: all caps, 2+ chars, no vowels pattern or known acronym
    if (_isAcronym(word)) return WordContentType.acronym;

    // Abbreviation: ends with period, short (Dr., etc., Mr.)
    if (_isAbbreviation(word)) return WordContentType.abbreviation;

    return WordContentType.normal;
  }

  bool _isUrl(String word) {
    final lower = word.toLowerCase();
    return lower.contains('http://') ||
        lower.contains('https://') ||
        lower.contains('www.') ||
        lower.contains('.com') ||
        lower.contains('.org') ||
        lower.contains('.net') ||
        RegExp(r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$').hasMatch(word);
  }

  bool _isCurrency(String word) {
    // Must start with a currency symbol and contain digits.
    const symbols = ['\$', '€', '£', '¥', '₹', '₽', 'Fr', 'kr'];
    final hasSymbol = symbols.any((s) => word.startsWith(s));
    if (!hasSymbol) return false;
    // Must contain at least one digit after the symbol.
    return RegExp(r'\d').hasMatch(word.substring(1));
  }

  bool _isPercentage(String word) {
    return word.endsWith('%') && RegExp(r'\d').hasMatch(word);
  }

  bool _isTime(String word) {
    // HH:MM or H:MM with optional AM/PM
    final timePattern = RegExp(r'^\d{1,2}:\d{2}(\s*(AM|PM|am|pm))?$');
    return timePattern.hasMatch(word);
  }

  bool _isDate(String word) {
    // YYYY-MM-DD, DD/MM/YYYY, MM/DD/YYYY
    final datePatterns = [
      RegExp(r'^\d{4}-\d{2}-\d{2}$'),
      RegExp(r'^\d{2}/\d{2}/\d{4}$'),
      RegExp(r'^\d{2}-\d{2}-\d{4}$'),
    ];
    return datePatterns.any((p) => p.hasMatch(word));
  }

  bool _isNumber(String word) {
    // Strip common separators and check if it's numeric.
    final cleaned = word.replaceAll(RegExp(r'[,.\s]'), '');
    // Allow leading sign.
    final normalized = cleaned.startsWith('+') || cleaned.startsWith('-')
        ? cleaned.substring(1)
        : cleaned;
    return normalized.isNotEmpty && int.tryParse(normalized) != null;
  }

  bool _isAcronym(String word) {
    // All uppercase, 2+ characters, no lowercase.
    if (word.length < 2) return false;
    if (word != word.toUpperCase()) return false;
    // Must be all letters (not numbers/punctuation).
    if (!RegExp(r'^[A-Z]+$').hasMatch(word)) return false;
    // Exclude single-letter words (A, I) and very short ones.
    if (word.length < 2) return false;
    // Known acronyms get flagged even if they look like words.
    const knownAcronyms = {
      'NASA', 'FBI', 'CIA', 'HTML', 'CSS', 'JS', 'API', 'URL', 'HTTP',
      'HTTPS', 'TCP', 'UDP', 'IP', 'DNS', 'SQL', 'JSON', 'XML', 'PDF',
      'GPS', 'USB', 'RAM', 'CPU', 'GPU', 'SSD', 'HDD', 'LED', 'LCD',
      'ATM', 'PIN', 'SIM', 'SMS', 'MMS', 'WiFi', 'Bluetooth', 'AI', 'ML',
    };
    return knownAcronyms.contains(word) || word.length >= 2;
  }

  bool _isAbbreviation(String word) {
    // Short word ending with period, typically 1-4 letters + period.
    if (!word.endsWith('.')) return false;
    final withoutPeriod = word.substring(0, word.length - 1);
    return withoutPeriod.length <= 4 && RegExp(r'^[a-zA-Z]+$').hasMatch(withoutPeriod);
  }

  /// Get the content-type multiplier for a given [WordContentType].
  double _contentTypeMultiplier(WordContentType type) {
    switch (type) {
      case WordContentType.normal:
        return 1.0;
      case WordContentType.number:
        return config.numberMultiplier;
      case WordContentType.date:
        return config.dateMultiplier;
      case WordContentType.time:
        return config.timeMultiplier;
      case WordContentType.currency:
        return config.currencyMultiplier;
      case WordContentType.percentage:
        return config.percentageMultiplier;
      case WordContentType.acronym:
        return config.acronymMultiplier;
      case WordContentType.url:
        return config.urlMultiplier;
      case WordContentType.abbreviation:
        return config.abbreviationMultiplier;
    }
  }

  /// Estimate syllable count using language-aware rules.
  ///
  /// For English: counts vowel groups. For CJK/Thai: each character is
  /// roughly one "syllable" (morpheme). For other scripts: falls back to
  /// vowel-group counting on the Latin alphabet.
  int _estimateSyllables(String word, String locale) {
    // Strip trailing punctuation for analysis.
    final clean = _stripTrailingPunctuation(word);
    if (clean.isEmpty) return 0;

    // CJK and Thai: each character is approximately one syllable/morpheme.
    if (_isCjkOrThai(clean)) {
      return clean.runes.length;
    }

    // Latin-script languages: count vowel groups.
    return _countVowelGroups(clean);
  }

  bool _isCjkOrThai(String text) {
    for (final rune in text.runes) {
      // CJK Unified Ideographs
      if (rune >= 0x4E00 && rune <= 0x9FFF) return true;
      // CJK Extension A
      if (rune >= 0x3400 && rune <= 0x4DBF) return true;
      // Hiragana
      if (rune >= 0x3040 && rune <= 0x309F) return true;
      // Katakana
      if (rune >= 0x30A0 && rune <= 0x30FF) return true;
      // Thai
      if (rune >= 0x0E00 && rune <= 0x0E7F) return true;
    }
    return false;
  }

  /// Count vowel groups in a Latin-script word.
  ///
  /// Each contiguous group of vowels counts as one syllable nucleus.
  /// Silent 'e' at the end is not counted (e.g., "make" = 1 syllable).
  int _countVowelGroups(String word) {
    final lower = word.toLowerCase();
    const vowels = 'aeiouyáéíóúàèìòùäëïöüâêîôûñ';

    int count = 0;
    bool inVowelGroup = false;
    bool trailingSilentE = false;

    for (int i = 0; i < lower.length; i++) {
      final ch = lower[i];
      final isVowel = vowels.contains(ch);

      if (isVowel) {
        if (!inVowelGroup) {
          count++;
          inVowelGroup = true;
        }
        // Track if this is a trailing 'e' (silent).
        trailingSilentE = (ch == 'e' && i == lower.length - 1);
      } else {
        inVowelGroup = false;
        trailingSilentE = false;
      }
    }

    // Don't count trailing silent 'e'.
    if (trailingSilentE && count > 1) {
      count--;
    }

    // Minimum 1 syllable for any non-empty word.
    return count.clamp(1, 10);
  }

  /// Compute a length factor: 0.0 for words at or below threshold,
  /// increasing linearly beyond it. Capped at 1.0 to avoid runaway.
  double _computeLengthFactor(String word) {
    final clean = _stripTrailingPunctuation(word);
    if (clean.length <= config.lengthThreshold) return 0.0;

    final excess = clean.length - config.lengthThreshold;
    // Cap at 1.0 (equivalent to ~12 extra characters beyond threshold).
    return (excess / 12.0).clamp(0.0, 1.0);
  }

  bool _isCommonWord(String word) {
    return _commonWords.contains(word.toLowerCase());
  }

  String _stripTrailingPunctuation(String word) {
    const punctuation = '.,!?;:\'"-)]}…';
    int endIndex = word.length;
    while (endIndex > 0 && punctuation.contains(word[endIndex - 1])) {
      endIndex--;
    }
    return word.substring(0, endIndex);
  }
}
