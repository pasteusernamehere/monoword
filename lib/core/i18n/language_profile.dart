/// Language profiles for the RSVP engine.
///
/// A [LanguageProfile] captures everything that varies between languages:
/// tokenization strategy, punctuation conventions, timing overrides, ORP
/// strategy, and text direction. Engine code should never contain
/// language-specific conditionals - it asks the active profile instead.
library;

import 'package:icu_kit/icu_kit.dart';

import '../services/word_tokenizer.dart';

/// Text direction for a language.
enum TextDirection { ltr, rtl }

/// How words are split from text.
enum SegmentationStrategy {
  /// Split on whitespace (Latin scripts with space-delimited words).
  whitespace,

  /// Use ICU4X ML/dictionary-based word segmentation (Thai, Japanese,
  /// Chinese) where whitespace does not mark word boundaries.
  icuWordBreak,
}

/// ORP placement strategy for a script.
enum OrpStrategy {
  /// Latin-script heuristic: fixed percentage from left edge.
  latinPercentage,

  /// CJK scripts: center of the token (no left/right recognition bias
  /// in the same way; visual center works best).
  centered,
}

/// Punctuation role classification, independent of the specific character.
enum PunctuationRole {
  none,
  comma,
  period,
  questionMark,
  exclamationMark,
  semicolon,
  colon,
  ellipsis,
  dash,
  openingQuote,
  closingQuote,
  openingBracket,
  closingBracket,
}

/// Describes one punctuation character's behavior in a language.
class PunctuationRule {
  const PunctuationRule({
    required this.character,
    required this.role,
    this.pauseMultiplier = 1.0,
  });

  /// The Unicode character (or grapheme) this rule matches.
  final String character;

  /// Linguistic role of this punctuation.
  final PunctuationRole role;

  /// Pause multiplier applied after a word carrying this punctuation.
  /// Opening punctuation should use 1.0 (no pause).
  final double pauseMultiplier;
}

/// A language profile: all language-specific behavior in one place.
class LanguageProfile {
  const LanguageProfile({
    required this.locale,
    required this.displayName,
    required this.segmentation,
    required this.direction,
    required this.orpStrategy,
    required this.punctuationRules,
    this.commaMultiplier = 1.5,
    this.periodMultiplier = 2.0,
    this.questionExclamationMultiplier = 1.8,
    this.paragraphMultiplier = 3.0,
    this.semicolonMultiplier = 1.6,
    this.colonMultiplier = 1.4,
  });

  /// BCP-47 locale tag (e.g. 'en', 'ja', 'zh', 'ar').
  final String locale;

  /// Human-readable name for UI display.
  final String displayName;

  /// How words are split from text.
  final SegmentationStrategy segmentation;

  /// Text direction.
  final TextDirection direction;

  /// ORP placement strategy for this script.
  final OrpStrategy orpStrategy;

  /// Language-specific punctuation rules (character -> role + pause).
  final List<PunctuationRule> punctuationRules;

  // Default pause multipliers (can be overridden per language).
  final double commaMultiplier;
  final double periodMultiplier;
  final double questionExclamationMultiplier;
  final double paragraphMultiplier;
  final double semicolonMultiplier;
  final double colonMultiplier;

  /// Whether this is a right-to-left language.
  bool get isRtl => direction == TextDirection.rtl;

  /// Look up the rule for a punctuation character, if any.
  ///
  /// Later entries in [punctuationRules] take precedence over earlier ones,
  /// so language-specific rules can override shared Latin-script defaults.
  PunctuationRule? ruleFor(String character) {
    PunctuationRule? match;
    for (final rule in punctuationRules) {
      if (rule.character == character) match = rule;
    }
    return match;
  }

  /// Classify the trailing punctuation of a word using this language's rules.
  ///
  /// Returns the role of the LAST significant trailing punctuation run.
  /// Opening punctuation never determines a pause; closing punctuation and
  /// sentence-enders do. Combined punctuation (e.g. ?!) yields one
  /// sentence-ending role, not two.
  PunctuationRole classifyTrailingPunctuation(String word) {
    if (word.isEmpty) return PunctuationRole.none;

    // Walk trailing characters, collecting the punctuation run.
    final trailing = <String>[];
    for (final rune in word.runes.toList().reversed) {
      final ch = String.fromCharCode(rune);
      // French sets marks off with a space: "Bonjour ! »".
      if (ch.trim().isEmpty) continue;
      if (ruleFor(ch) != null) {
        trailing.add(ch);
      } else {
        break;
      }
    }

    if (trailing.isEmpty) return PunctuationRole.none;

    // Determine the dominant role of the trailing run:
    // - If any sentence-ender is present, that wins (?! -> question).
    // - Closing quotes/brackets after a sentence-ender do NOT add a second
    //   pause; the sentence-ender role is returned.
    // - Pure closing punctuation (quote/bracket only) returns that role.
    PunctuationRole? sentenceEnder;
    PunctuationRole? commaLike;
    PunctuationRole? pureClosing;

    for (final ch in trailing.reversed) {
      final rule = ruleFor(ch)!;
      switch (rule.role) {
        case PunctuationRole.period:
          sentenceEnder ??= PunctuationRole.period;
        case PunctuationRole.questionMark:
          sentenceEnder ??= PunctuationRole.questionMark;
        case PunctuationRole.exclamationMark:
          sentenceEnder ??= PunctuationRole.exclamationMark;
        case PunctuationRole.ellipsis:
          sentenceEnder ??= PunctuationRole.period;
        case PunctuationRole.comma:
          commaLike ??= PunctuationRole.comma;
        case PunctuationRole.semicolon:
          commaLike ??= PunctuationRole.semicolon;
        case PunctuationRole.colon:
          commaLike ??= PunctuationRole.colon;
        case PunctuationRole.closingQuote:
        case PunctuationRole.closingBracket:
          pureClosing ??= rule.role;
        case PunctuationRole.openingQuote:
        case PunctuationRole.openingBracket:
        // Opening punctuation contributes no pause.
        case PunctuationRole.none:
        case PunctuationRole.dash:
          break;
      }
    }

    return sentenceEnder ?? commaLike ?? pureClosing ?? PunctuationRole.none;
  }
}

/// Registry of supported language profiles.
///
/// Engine code obtains profiles through [LanguageProfiles.forLocale] and
/// never branches on language directly.
class LanguageProfiles {
  LanguageProfiles._();

  static LanguageProfile? _byLocale(String locale) {
    final normalized = locale.toLowerCase().replaceAll('_', '-');
    // Exact match first, then primary subtag match ('en-US' -> 'en').
    for (final profile in _all) {
      if (profile.locale.toLowerCase() == normalized) return profile;
    }
    final primary = normalized.split('-').first;
    for (final profile in _all) {
      if (profile.locale.toLowerCase() == primary) return profile;
    }
    return null;
  }

  /// Get the profile for a locale tag, falling back to [english].
  static LanguageProfile forLocale(String locale) {
    return _byLocale(locale) ?? english;
  }

  /// Whether [profile] is one the script-based [LanguageDetector] cannot tell
  /// apart from English.
  static bool isLatinScript(LanguageProfile profile) => const {
        'en', 'fr', 'es', 'de', 'it', 'pt', //
      }.contains(profile.locale);

  /// All supported profiles.
  static List<LanguageProfile> get all => List.unmodifiable(_all);

  static const LanguageProfile english = LanguageProfile(
    locale: 'en',
    displayName: 'English',
    segmentation: SegmentationStrategy.whitespace,
    direction: TextDirection.ltr,
    orpStrategy: OrpStrategy.latinPercentage,
    punctuationRules: _commonLatinPunctuation,
  );

  static const LanguageProfile french = LanguageProfile(
    locale: 'fr',
    displayName: 'French',
    segmentation: SegmentationStrategy.whitespace,
    direction: TextDirection.ltr,
    orpStrategy: OrpStrategy.latinPercentage,
    punctuationRules: [
      ..._commonLatinPunctuation,
      // French guillemets with non-breaking spaces (U+00A0, U+202F).
      PunctuationRule(
        character: '\u00AB', // «
        role: PunctuationRole.openingQuote,
      ),
      PunctuationRule(
        character: '\u00BB', // »
        role: PunctuationRole.closingQuote,
        pauseMultiplier: 1.0,
      ),
      // French question mark has a space before it (U+00A0/U+202F); the
      // mark itself still ends the sentence.
    ],
  );

  static const LanguageProfile spanish = LanguageProfile(
    locale: 'es',
    displayName: 'Spanish',
    segmentation: SegmentationStrategy.whitespace,
    direction: TextDirection.ltr,
    orpStrategy: OrpStrategy.latinPercentage,
    punctuationRules: [
      ..._commonLatinPunctuation,
      // Opening question/exclamation marks introduce NO pause.
      PunctuationRule(
        character: '\u00BF', // ¿
        role: PunctuationRole.openingQuote,
      ),
      PunctuationRule(
        character: '\u00A1', // ¡
        role: PunctuationRole.openingQuote,
      ),
    ],
  );

  static const LanguageProfile german = LanguageProfile(
    locale: 'de',
    displayName: 'German',
    segmentation: SegmentationStrategy.whitespace,
    direction: TextDirection.ltr,
    orpStrategy: OrpStrategy.latinPercentage,
    punctuationRules: [
      ..._commonLatinPunctuation,
      // German quotation marks „ “
      PunctuationRule(
        character: '\u201E', // „
        role: PunctuationRole.openingQuote,
      ),
      PunctuationRule(
        character: '\u201C', // “
        role: PunctuationRole.closingQuote,
        pauseMultiplier: 1.0,
      ),
    ],
  );

  static const LanguageProfile italian = LanguageProfile(
    locale: 'it',
    displayName: 'Italian',
    segmentation: SegmentationStrategy.whitespace,
    direction: TextDirection.ltr,
    orpStrategy: OrpStrategy.latinPercentage,
    punctuationRules: _commonLatinPunctuation,
  );

  static const LanguageProfile portuguese = LanguageProfile(
    locale: 'pt',
    displayName: 'Portuguese',
    segmentation: SegmentationStrategy.whitespace,
    direction: TextDirection.ltr,
    orpStrategy: OrpStrategy.latinPercentage,
    punctuationRules: _commonLatinPunctuation,
  );

  static const LanguageProfile japanese = LanguageProfile(
    locale: 'ja',
    displayName: 'Japanese',
    segmentation: SegmentationStrategy.icuWordBreak,
    direction: TextDirection.ltr,
    orpStrategy: OrpStrategy.centered,
    punctuationRules: [
      // Full-width CJK punctuation.
      PunctuationRule(
        character: '\u3002', // 。 full stop
        role: PunctuationRole.period,
      ),
      PunctuationRule(
        character: '\u3001', // 、 ideographic comma
        role: PunctuationRole.comma,
      ),
      PunctuationRule(
        character: '\uFF1F', // ？ full-width question mark
        role: PunctuationRole.questionMark,
      ),
      PunctuationRule(
        character: '\uFF01', // ！ full-width exclamation
        role: PunctuationRole.exclamationMark,
      ),
      // Corner brackets.
      PunctuationRule(
        character: '\u300C', // 「
        role: PunctuationRole.openingQuote,
      ),
      PunctuationRule(
        character: '\u300D', // 」
        role: PunctuationRole.closingQuote,
        pauseMultiplier: 1.0,
      ),
      PunctuationRule(
        character: '\u300E', // 『
        role: PunctuationRole.openingQuote,
      ),
      PunctuationRule(
        character: '\u300F', // 』
        role: PunctuationRole.closingQuote,
        pauseMultiplier: 1.0,
      ),
      // Full-width parentheses.
      PunctuationRule(
        character: '\uFF08', // （
        role: PunctuationRole.openingBracket,
      ),
      PunctuationRule(
        character: '\uFF09', // ）
        role: PunctuationRole.closingBracket,
        pauseMultiplier: 1.0,
      ),
    ],
  );

  static const LanguageProfile chinese = LanguageProfile(
    locale: 'zh',
    displayName: 'Chinese (Simplified)',
    segmentation: SegmentationStrategy.icuWordBreak,
    direction: TextDirection.ltr,
    orpStrategy: OrpStrategy.centered,
    punctuationRules: [
      PunctuationRule(
        character: '\u3002', // 。 full stop
        role: PunctuationRole.period,
      ),
      PunctuationRule(
        character: '\uFF0C', // ， full-width comma
        role: PunctuationRole.comma,
      ),
      PunctuationRule(
        character: '\u3001', // 、 enumeration comma
        role: PunctuationRole.comma,
      ),
      PunctuationRule(
        character: '\uFF1F', // ？ full-width question mark
        role: PunctuationRole.questionMark,
      ),
      PunctuationRule(
        character: '\uFF01', // ！ full-width exclamation
        role: PunctuationRole.exclamationMark,
      ),
      // Full-width curly quotes (simplified Chinese convention).
      PunctuationRule(
        character: '\u201C', // “
        role: PunctuationRole.openingQuote,
      ),
      PunctuationRule(
        character: '\u201D', // ”
        role: PunctuationRole.closingQuote,
        pauseMultiplier: 1.0,
      ),
    ],
  );

  static const LanguageProfile arabic = LanguageProfile(
    locale: 'ar',
    displayName: 'Arabic',
    segmentation: SegmentationStrategy.whitespace,
    direction: TextDirection.rtl,
    orpStrategy: OrpStrategy.latinPercentage,
    punctuationRules: [
      // Arabic-specific punctuation.
      PunctuationRule(
        character: '\u060C', // ، Arabic comma
        role: PunctuationRole.comma,
      ),
      PunctuationRule(
        character: '\u061B', // ؛ Arabic semicolon
        role: PunctuationRole.semicolon,
      ),
      PunctuationRule(
        character: '\u061F', // ؟ Arabic question mark
        role: PunctuationRole.questionMark,
      ),
      // ASCII punctuation also appears in Arabic text.
      PunctuationRule(
        character: ',',
        role: PunctuationRole.comma,
      ),
      PunctuationRule(
        character: '.',
        role: PunctuationRole.period,
      ),
      PunctuationRule(
        character: '?',
        role: PunctuationRole.questionMark,
      ),
    ],
  );

  static const LanguageProfile hindi = LanguageProfile(
    locale: 'hi',
    displayName: 'Hindi',
    segmentation: SegmentationStrategy.whitespace,
    direction: TextDirection.ltr,
    orpStrategy: OrpStrategy.latinPercentage,
    punctuationRules: [
      // Devanagari danda (sentence end) and double danda.
      PunctuationRule(
        character: '\u0964', // । danda
        role: PunctuationRole.period,
      ),
      PunctuationRule(
        character: '\u0965', // ॥ double danda
        role: PunctuationRole.period,
      ),
      ..._commonLatinPunctuation,
    ],
  );

  static const LanguageProfile thai = LanguageProfile(
    locale: 'th',
    displayName: 'Thai',
    segmentation: SegmentationStrategy.icuWordBreak,
    direction: TextDirection.ltr,
    orpStrategy: OrpStrategy.centered,
    punctuationRules: [
      ..._commonLatinPunctuation,
    ],
  );

  static const List<LanguageProfile> _all = [
    english,
    french,
    spanish,
    german,
    italian,
    portuguese,
    japanese,
    chinese,
    arabic,
    hindi,
    thai,
  ];

  /// Punctuation rules shared by Latin-script languages.
  static const List<PunctuationRule> _commonLatinPunctuation = [
    PunctuationRule(character: ',', role: PunctuationRole.comma),
    PunctuationRule(character: '.', role: PunctuationRole.period),
    PunctuationRule(character: '?', role: PunctuationRole.questionMark),
    PunctuationRule(character: '!', role: PunctuationRole.exclamationMark),
    PunctuationRule(character: ';', role: PunctuationRole.semicolon),
    PunctuationRule(character: ':', role: PunctuationRole.colon),
    PunctuationRule(
      character: '\u2026', // … ellipsis
      role: PunctuationRole.ellipsis,
    ),
    PunctuationRule(
      character: '\u2014', // — em dash
      role: PunctuationRole.dash,
    ),
    PunctuationRule(
      character: '\u2013', // – en dash
      role: PunctuationRole.dash,
    ),
    PunctuationRule(
      character: '"',
      role: PunctuationRole.closingQuote,
      pauseMultiplier: 1.0,
    ),
    PunctuationRule(
      character: '\u201C', // “ opening double quote
      role: PunctuationRole.openingQuote,
    ),
    PunctuationRule(
      character: '\u201D', // ” closing double quote
      role: PunctuationRole.closingQuote,
      pauseMultiplier: 1.0,
    ),
    PunctuationRule(
      character: '(',
      role: PunctuationRole.openingBracket,
    ),
    PunctuationRule(
      character: ')',
      role: PunctuationRole.closingBracket,
      pauseMultiplier: 1.0,
    ),
    PunctuationRule(
      character: '[',
      role: PunctuationRole.openingBracket,
    ),
    PunctuationRule(
      character: ']',
      role: PunctuationRole.closingBracket,
      pauseMultiplier: 1.0,
    ),
  ];
}

/// Detects the likely language of text using script analysis.
///
/// Uses Unicode script detection (via icu_kit property maps where a full
/// script map is unavailable, falls back to rune-range checks) to pick a
/// profile. Mixed-script text uses the dominant script.
class LanguageDetector {
  LanguageDetector._();

  /// Detect the best-matching [LanguageProfile] for [text].
  static LanguageProfile detect(String text) {
    if (text.isEmpty) return LanguageProfiles.english;

    // Count code points per script family.
    int latin = 0, han = 0, kana = 0, hangul = 0, arabic = 0;
    int devanagari = 0, thai = 0, other = 0;

    for (final rune in text.runes) {
      if (_isLatin(rune)) {
        latin++;
      } else if (_isKana(rune)) {
        kana++;
      } else if (_isHan(rune)) {
        han++;
      } else if (_isHangul(rune)) {
        hangul++;
      } else if (_isArabic(rune)) {
        arabic++;
      } else if (_isDevanagari(rune)) {
        devanagari++;
      } else if (_isThai(rune)) {
        thai++;
      } else if (!_isWhitespaceOrPunctuation(rune)) {
        other++;
      }
    }

    // Kana forces Japanese even when Han is present, but a quoted Japanese
    // word must not switch an otherwise Latin text.
    if (kana > 0 && kana + han > latin) return LanguageProfiles.japanese;
    // Han-dominant text is Chinese (simplified profile covers traditional
    // reading too; segmentation is script-based, not character-simplified).
    if (han > kana + latin && han >= arabic) {
      return LanguageProfiles.chinese;
    }
    if (arabic > latin && arabic > other) return LanguageProfiles.arabic;
    if (devanagari > latin && devanagari > other) {
      return LanguageProfiles.hindi;
    }
    if (thai > latin && thai > other) return LanguageProfiles.thai;
    if (hangul > 0) {
      // Korean: no dedicated profile yet; whitespace segmentation is wrong
      // but we have no Korean postcard. Document as a known limitation.
      return LanguageProfiles.english;
    }

    return LanguageProfiles.english;
  }

  static bool _isLatin(int r) =>
      (r >= 0x0041 && r <= 0x024F) || // Basic Latin + Latin Extended
      (r >= 0x1E00 && r <= 0x1EFF); // Latin Extended Additional

  static bool _isHan(int r) =>
      (r >= 0x4E00 && r <= 0x9FFF) || // CJK Unified Ideographs
      (r >= 0x3400 && r <= 0x4DBF) || // Extension A
      (r >= 0xF900 && r <= 0xFAFF); // Compatibility Ideographs

  static bool _isKana(int r) =>
      (r >= 0x3040 && r <= 0x309F) || // Hiragana
      (r >= 0x30A0 && r <= 0x30FF); // Katakana

  static bool _isHangul(int r) =>
      (r >= 0xAC00 && r <= 0xD7AF) || // Hangul Syllables
      (r >= 0x1100 && r <= 0x11FF); // Jamo

  static bool _isArabic(int r) =>
      (r >= 0x0600 && r <= 0x06FF) || // Arabic
      (r >= 0x0750 && r <= 0x077F); // Arabic Supplement

  static bool _isDevanagari(int r) => r >= 0x0900 && r <= 0x097F;

  static bool _isThai(int r) => r >= 0x0E00 && r <= 0x0E7F;

  static bool _isWhitespaceOrPunctuation(int r) =>
      r == 0x20 || r == 0x0A || r == 0x09 || r == 0x0D ||
      (r >= 0x2000 && r <= 0x206F) || // General punctuation
      (r >= 0x3000 && r <= 0x303F) || // CJK symbols
      (r >= 0xFF00 && r <= 0xFFEF); // Full-width forms
}

/// Tokenizes text using the active [LanguageProfile].
///
/// Whitespace languages split like [WordTokenizer]; Thai, Japanese and Chinese
/// use ICU segmentation, since they do not put spaces between words.
class MultilingualTokenizer {
  MultilingualTokenizer._();

  static final Map<String, IcuSegmenter> _segmenters = {};

  /// Tokenize [text] using the profile for [locale].
  ///
  /// Free-standing punctuation never becomes a word of its own: opening marks
  /// join the following word, closing marks and sentence-enders the preceding
  /// one.
  static List<TokenizedWord> tokenize(String text, String locale) {
    final profile = LanguageProfiles.forLocale(locale);
    final usesIcu = profile.segmentation == SegmentationStrategy.icuWordBreak;
    final words = <TokenizedWord>[];

    for (final paragraph in text.split(_paragraphBreak)) {
      final merged = _mergePunctuation(
        usesIcu ? _icuSegments(paragraph, profile) : paragraph.split(_spaces),
        profile,
        separator: usesIcu ? '' : ' ',
      );
      final isFirstParagraph = words.isEmpty;
      for (final (i, word) in merged.indexed) {
        words.add(
          _makeWord(
            word,
            words.length,
            profile,
            isParagraphStart: i == 0 && !isFirstParagraph,
          ),
        );
      }
    }
    return words;
  }

  static final _paragraphBreak = RegExp(r'\n\s*\n');
  static final _spaces = RegExp(r'\s+');

  static Iterable<String> _icuSegments(String text, LanguageProfile profile) =>
      _segmenters
          .putIfAbsent(
            profile.locale,
            () => IcuSegmenter.word(locale: profile.locale),
          )
          .segments(text)
          .map((segment) => segment.text.trim());

  static List<String> _mergePunctuation(
    Iterable<String> tokens,
    LanguageProfile profile, {
    required String separator,
  }) {
    final words = <String>[];
    String opening = '';

    for (final token in tokens) {
      if (token.isEmpty) continue;

      switch (_punctuationKind(token, profile)) {
        case _PunctuationKind.opening:
          opening += token + separator;
        case _PunctuationKind.closing when opening.isEmpty && words.isNotEmpty:
          words.last += separator + token;
        case _PunctuationKind.closing || _PunctuationKind.none:
          words.add(opening + token);
          opening = '';
      }
    }

    if (opening.isNotEmpty) words.add(opening.trim());
    return words;
  }

  /// Classifies a token made up entirely of punctuation; anything containing a
  /// letter, digit or dash is a word.
  static _PunctuationKind _punctuationKind(String token, LanguageProfile p) {
    var kind = _PunctuationKind.opening;
    for (final rune in token.runes) {
      switch (p.ruleFor(String.fromCharCode(rune))?.role) {
        case null || PunctuationRole.none || PunctuationRole.dash:
          return _PunctuationKind.none;
        case PunctuationRole.openingQuote || PunctuationRole.openingBracket:
          break;
        default:
          kind = _PunctuationKind.closing;
      }
    }
    return kind;
  }

  static TokenizedWord _makeWord(
    String text,
    int wordIndex,
    LanguageProfile profile, {
    required bool isParagraphStart,
  }) {
    final role = profile.classifyTrailingPunctuation(text);

    return TokenizedWord(
      text: text,
      wordIndex: wordIndex,
      hasComma: role == PunctuationRole.comma,
      hasPeriod: role == PunctuationRole.period,
      hasQuestionMark: role == PunctuationRole.questionMark,
      hasExclamation: role == PunctuationRole.exclamationMark,
      hasSemicolon: role == PunctuationRole.semicolon,
      hasColon: role == PunctuationRole.colon,
      isParagraphStart: isParagraphStart,
    );
  }
}

enum _PunctuationKind { none, opening, closing }
