import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../../../core/i18n/language_profile.dart';
import '../../../core/services/orp_calculator.dart';

/// Widget that displays a single word with ORP (Optimal Recognition Point) alignment.
///
/// The ORP character is positioned at a fixed location on screen, allowing
/// readers to focus on one point while words change around it.
///
/// Language-aware: [LanguageProfile] determines the ORP placement strategy
/// (Latin percentage vs centered for CJK/Thai) and the text direction
/// (RTL for Arabic). Pass [profile] to enable; defaults to English.
class OrpWordDisplay extends StatelessWidget {
  const OrpWordDisplay({
    super.key,
    required this.word,
    this.fontSize = 48.0,
    this.showOrpHighlight = false,
    this.orpColor,
    this.profile,
  });

  /// The word to display
  final String word;

  /// Font size for the word (default: 48sp for readability)
  final double fontSize;

  /// Whether to highlight the ORP character with a colored underline
  final bool showOrpHighlight;

  /// Color for ORP highlighting (defaults to theme's primary color)
  final Color? orpColor;

  /// Language profile controlling ORP strategy and text direction.
  /// Defaults to English when null.
  final LanguageProfile? profile;

  @override
  Widget build(BuildContext context) {
    if (word.isEmpty) {
      return const SizedBox.shrink();
    }

    final languageProfile = profile ?? LanguageProfiles.english;
    final orpIndex = OrpCalculator.calculateForProfile(word, languageProfile);
    final theme = Theme.of(context);
    final highlightColor = orpColor ?? theme.colorScheme.primary;

    // Split word into parts: before ORP, ORP character, and after ORP.
    // Use runes so RTL scripts and combining marks are not split mid-cluster.
    final runes = word.runes.toList();
    final beforeOrp = orpIndex > 0
        ? String.fromCharCodes(runes.sublist(0, orpIndex))
        : '';
    final orpChar =
        orpIndex < runes.length ? String.fromCharCode(runes[orpIndex]) : '';
    final afterOrp = orpIndex < runes.length - 1
        ? String.fromCharCodes(runes.sublist(orpIndex + 1))
        : '';

    // Wrap in Directionality for correct RTL rendering (Arabic etc.).
    final direction = languageProfile.isRtl
        ? ui.TextDirection.rtl
        : ui.TextDirection.ltr;

    return Directionality(
      textDirection: direction,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: RichText(
            text: TextSpan(
              style: theme.textTheme.displayMedium?.copyWith(
                fontSize: fontSize,
                fontWeight: FontWeight.w500,
                color: theme.colorScheme.onSurface,
              ),
              children: [
                // Text before ORP
                TextSpan(text: beforeOrp),

                // ORP character (optionally highlighted with color)
                TextSpan(
                  text: orpChar,
                  style: showOrpHighlight
                      ? TextStyle(
                          color: highlightColor,
                          fontWeight: FontWeight.w700,
                        )
                      : null,
                ),

                // Text after ORP
                TextSpan(text: afterOrp),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
