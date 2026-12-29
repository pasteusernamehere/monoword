import '../i18n/language_profile.dart';
import '../services/word_tokenizer.dart';

/// Configuration for punctuation pause multipliers.
///
/// Controls how much extra time is added to word presentation duration
/// based on punctuation and paragraph boundaries.
class PauseConfig {
  const PauseConfig({
    this.commaMultiplier = 1.5,
    this.periodMultiplier = 2.0,
    this.questionExclamationMultiplier = 1.8,
    this.paragraphMultiplier = 3.0,
    this.semicolonMultiplier = 1.6,
    this.colonMultiplier = 1.4,
  });

  /// Multiplier applied to words ending with a comma (default: 1.5x)
  final double commaMultiplier;

  /// Multiplier applied to words ending with a period (default: 2.0x)
  final double periodMultiplier;

  /// Multiplier applied to words with question or exclamation marks (default: 1.8x)
  final double questionExclamationMultiplier;

  /// Multiplier applied to paragraph starts (default: 3.0x)
  final double paragraphMultiplier;

  /// Multiplier applied to words ending with a semicolon (default: 1.6x)
  final double semicolonMultiplier;

  /// Multiplier applied to words ending with a colon (default: 1.4x)
  final double colonMultiplier;

  /// Create a default configuration with standard multipliers.
  factory PauseConfig.defaultConfig() {
    return const PauseConfig();
  }

  /// Create a configuration from a [LanguageProfile]'s default multipliers.
  ///
  /// Lets each language define its own punctuation timing (e.g. Japanese
  /// full-stop pauses) while keeping the same [PauseConfig] application
  /// logic used by the engine.
  factory PauseConfig.fromLanguageProfile(LanguageProfile profile) {
    return PauseConfig(
      commaMultiplier: profile.commaMultiplier,
      periodMultiplier: profile.periodMultiplier,
      questionExclamationMultiplier: profile.questionExclamationMultiplier,
      paragraphMultiplier: profile.paragraphMultiplier,
      semicolonMultiplier: profile.semicolonMultiplier,
      colonMultiplier: profile.colonMultiplier,
    );
  }

  /// Apply the appropriate multiplier to a base duration based on word punctuation.
  ///
  /// Returns the adjusted duration in milliseconds.
  /// Paragraph breaks take precedence over punctuation within the word.
  int applyMultiplier(int baseDurationMs, TokenizedWord word) {
    // Paragraph start gets highest priority (longest pause)
    if (word.isParagraphStart) {
      return (baseDurationMs * paragraphMultiplier).round();
    }

    // Apply punctuation multipliers in order of importance
    if (word.hasPeriod) {
      return (baseDurationMs * periodMultiplier).round();
    } else if (word.hasQuestionMark || word.hasExclamation) {
      return (baseDurationMs * questionExclamationMultiplier).round();
    } else if (word.hasComma) {
      return (baseDurationMs * commaMultiplier).round();
    } else if (word.hasSemicolon) {
      return (baseDurationMs * semicolonMultiplier).round();
    } else if (word.hasColon) {
      return (baseDurationMs * colonMultiplier).round();
    }

    // No punctuation - use base duration
    return baseDurationMs;
  }
}
