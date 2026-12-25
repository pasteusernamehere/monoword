import 'package:material_ui/material_ui.dart';

import '../../../core/services/orp_calculator.dart';

/// Widget that displays a single word with ORP (Optimal Recognition Point) alignment.
/// 
/// The ORP character is positioned at a fixed location on screen, allowing
/// readers to focus on one point while words change around it.
class OrpWordDisplay extends StatelessWidget {
  const OrpWordDisplay({
    super.key,
    required this.word,
    this.fontSize = 48.0,
    this.showOrpHighlight = false,
    this.orpColor,
  });

  /// The word to display
  final String word;

  /// Font size for the word (default: 48sp for readability)
  final double fontSize;

  /// Whether to highlight the ORP character with a colored underline
  final bool showOrpHighlight;

  /// Color for ORP highlighting (defaults to theme's primary color)
  final Color? orpColor;

  @override
  Widget build(BuildContext context) {
    if (word.isEmpty) {
      return const SizedBox.shrink();
    }

    final orpIndex = OrpCalculator.calculate(word);
    final theme = Theme.of(context);
    final highlightColor = orpColor ?? theme.colorScheme.primary;

    // Split word into parts: before ORP, ORP character, and after ORP
    final beforeOrp = orpIndex > 0 ? word.substring(0, orpIndex) : '';
    final orpChar = orpIndex < word.length ? word[orpIndex] : '';
    final afterOrp = orpIndex < word.length - 1 ? word.substring(orpIndex + 1) : '';

    return Center(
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
              
              // ORP character (optionally highlighted)
              WidgetSpan(
                alignment: PlaceholderAlignment.baseline,
                baseline: TextBaseline.alphabetic,
                child: showOrpHighlight
                    ? Container(
                        decoration: BoxDecoration(
                          border: Border(
                            bottom: BorderSide(
                              color: highlightColor,
                              width: 3.0,
                            ),
                          ),
                        ),
                        child: Text(orpChar),
                      )
                    : Text(orpChar),
              ),
              
              // Text after ORP
              TextSpan(text: afterOrp),
            ],
          ),
        ),
      ),
    );
  }
}
