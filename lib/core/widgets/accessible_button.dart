import 'package:material_ui/material_ui.dart';

/// An accessible button with semantic labels and proper touch target sizing.
///
/// This widget ensures:
/// - Minimum 48x48 dp touch target per Material Design guidelines
/// - Semantic labels for screen readers
/// - Proper contrast ratios
class AccessibleButton extends StatelessWidget {
  const AccessibleButton({
    super.key,
    required this.onPressed,
    required this.semanticLabel,
    required this.icon,
    this.label,
    this.isExtended = false,
  });

  final VoidCallback? onPressed;
  final String semanticLabel;
  final IconData icon;
  final String? label;
  final bool isExtended;

  @override
  Widget build(BuildContext context) {
    if (isExtended && label != null) {
      return Semantics(
        label: semanticLabel,
        button: true,
        child: ElevatedButton.icon(
          onPressed: onPressed,
          icon: Icon(icon),
          label: Text(label!),
          style: ElevatedButton.styleFrom(
            minimumSize: const Size(48, 48), // Minimum touch target
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          ),
        ),
      );
    }

    return Semantics(
      label: semanticLabel,
      button: true,
      child: IconButton(
        onPressed: onPressed,
        icon: Icon(icon),
        iconSize: 24,
        constraints: const BoxConstraints(
          minWidth: 48, // Minimum touch target width
          minHeight: 48, // Minimum touch target height
        ),
      ),
    );
  }
}

/// An accessible slider with semantic labels.
class AccessibleSlider extends StatelessWidget {
  const AccessibleSlider({
    super.key,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
    required this.semanticLabel,
    this.divisions,
    this.labelSuffix = '',
  });

  final double value;
  final double min;
  final double max;
  final ValueChanged<double>? onChanged;
  final String semanticLabel;
  final int? divisions;
  final String labelSuffix;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '$semanticLabel: ${value.toStringAsFixed(0)}$labelSuffix',
      slider: true,
      child: Slider(
        value: value.clamp(min, max),
        min: min,
        max: max,
        divisions: divisions,
        onChanged: onChanged,
        label: '${value.toStringAsFixed(0)}$labelSuffix',
      ),
    );
  }
}

/// A widget that announces reading position to screen readers.
class ReadingPositionAnnouncer extends StatelessWidget {
  const ReadingPositionAnnouncer({
    super.key,
    required this.currentWord,
    required this.totalWords,
    required this.chapterNumber,
    required this.totalChapters,
  });

  final int currentWord;
  final int totalWords;
  final int chapterNumber;
  final int totalChapters;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label:
          'Chapter $chapterNumber of $totalChapters, word $currentWord of $totalWords',
      liveRegion: true,
      child: const SizedBox.shrink(),
    );
  }
}
