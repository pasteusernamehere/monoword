import 'language_profile.dart';

/// Finds the [LanguageProfile] for a text.
abstract final class LanguageDetector {
  /// The languages whose script looks the same as English.
  static const _latin = [
    LanguageProfile.english,
    LanguageProfile.french,
    LanguageProfile.spanish,
    LanguageProfile.german,
    LanguageProfile.italian,
    LanguageProfile.portuguese,
  ];

  /// Detects the language of [text] from its script.
  ///
  /// The script says nothing about which Latin-script language it is, so there
  /// the language [declared] by the book decides, such as "fr" or "pt-BR".
  /// Anything unknown is read like English: split at spaces.
  static LanguageProfile detect(String text, {String? declared}) {
    var latin = 0, han = 0, kana = 0, arabic = 0, devanagari = 0, thai = 0;
    for (final rune in text.runes) {
      switch (rune) {
        case >= 0x0041 && <= 0x024F || >= 0x1E00 && <= 0x1EFF:
          latin++;
        case >= 0x3040 && <= 0x30FF:
          kana++;
        case >= 0x3400 && <= 0x4DBF ||
              >= 0x4E00 && <= 0x9FFF ||
              >= 0xF900 && <= 0xFAFF:
          han++;
        case >= 0x0600 && <= 0x06FF || >= 0x0750 && <= 0x077F:
          arabic++;
        case >= 0x0900 && <= 0x097F:
          devanagari++;
        case >= 0x0E00 && <= 0x0E7F:
          thai++;
      }
    }

    // Japanese mixes in Han characters, so any kana decides, unless it is
    // only a quote in a Latin text.
    if (kana > 0 && kana + han > latin) return LanguageProfile.japanese;
    if (han > latin) return LanguageProfile.chinese;
    if (arabic > latin) return LanguageProfile.arabic;
    if (devanagari > latin) return LanguageProfile.hindi;
    if (thai > latin) return LanguageProfile.thai;

    final language = declared?.toLowerCase().split(RegExp('[-_]')).first;
    return _latin.firstWhere(
      (profile) => profile.locale == language,
      orElse: () => LanguageProfile.english,
    );
  }
}
