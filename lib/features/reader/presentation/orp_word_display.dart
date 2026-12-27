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
///
/// Supports configurable highlighting, font, alignment, and display width.
class OrpWordDisplay extends StatelessWidget {
  const OrpWordDisplay({
    super.key,
    required this.word,
    this.fontSize = 48.0,
    this.showOrpHighlight = false,
    this.orpColor,
    this.profile,
    this.config,
    this.alignment = WordAlignment.center,
    this.displayWidthFactor = 1.0,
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

  /// Full ORP configuration (overrides individual properties if provided).
  final OrpConfig? config;

  /// Word alignment within the display area.
  final WordAlignment alignment;

  /// Display width as a factor of available space (0.1-1.0).
  final double displayWidthFactor;

  @override
  Widget build(BuildContext context) {
    if (word.isEmpty) {
      return const SizedBox.shrink();
    }

    final languageProfile = profile ?? LanguageProfiles.english;
    final effectiveConfig = config ?? OrpConfig.defaultConfig();
    
    // Use config values if provided, otherwise use individual parameters.
    final effectiveFontSize = config?.fontSize ?? fontSize;
    final effectiveHighlight = config?.highlightEnabled ?? showOrpHighlight;
    final effectiveAlignment = config?.alignment ?? alignment;
    final effectiveWidthFactor = config?.displayWidthFactor ?? displayWidthFactor;

    final orpIndex = OrpCalculator.calculateForProfile(word, languageProfile);
    final theme = Theme.of(context);
    
    // Determine highlight color.
    Color highlightColor;
    if (orpColor != null) {
      highlightColor = orpColor!;
    } else if (effectiveConfig.highlightColor != null) {
      highlightColor = Color(effectiveConfig.highlightColor!);
    } else {
      highlightColor = theme.colorScheme.primary;
    }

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

    // Determine font family.
    final fontFamily = effectiveConfig.fontFamily != 'System'
        ? effectiveConfig.fontFamily
        : null;

    // Build the text widget with proper alignment.
    final textWidget = RichText(
      text: TextSpan(
        style: theme.textTheme.displayMedium?.copyWith(
          fontSize: effectiveFontSize,
          fontWeight: FontWeight.w500,
          color: theme.colorScheme.onSurface,
          fontFamily: fontFamily,
        ),
        children: [
          // Text before ORP
          TextSpan(text: beforeOrp),

          // ORP character (optionally highlighted with color)
          TextSpan(
            text: orpChar,
            style: effectiveHighlight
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
    );

    // Apply alignment and width constraints.
    Widget alignedWidget;
    switch (effectiveAlignment) {
      case WordAlignment.center:
        alignedWidget = Center(child: textWidget);
        break;
      case WordAlignment.left:
        alignedWidget = Align(alignment: Alignment.centerLeft, child: textWidget);
        break;
      case WordAlignment.right:
        alignedWidget = Align(alignment: Alignment.centerRight, child: textWidget);
        break;
      case WordAlignment.orpFixed:
        // For ORP-fixed alignment, we'd need to measure text width and position
        // accordingly. For now, fall back to center.
        alignedWidget = Center(child: textWidget);
        break;
    }

    return Directionality(
      textDirection: direction,
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final maxWidth = constraints.maxWidth * effectiveWidthFactor;
            return ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxWidth),
              child: alignedWidget,
            );
          },
        ),
      ),
    );
  }
}
