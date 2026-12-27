/// Bidirectional text utilities for the RSVP engine.
///
/// Wraps ICU4X's UAX #9 implementation to provide paragraph direction
/// detection and visual reordering for mixed-direction content (e.g.
/// Arabic sentences with embedded Latin words or numbers).
library;

import 'package:icu_kit/icu_kit.dart';

/// Result of analyzing a text run for bidirectional properties.
class BidiAnalysis {
  const BidiAnalysis({
    required this.text,
    required this.isRtl,
    required this.direction,
    required this.visualText,
  });

  /// The original logical-order text.
  final String text;

  /// Whether the dominant paragraph direction is right-to-left.
  final bool isRtl;

  /// The resolved paragraph direction (ltr / rtl / mixed).
  final BidiDirection direction;

  /// The text reordered into visual (display) order per UAX #9.
  ///
  /// For pure-LTR or pure-RTL single-direction text this equals [text]
  /// with runs in the correct visual sequence; for mixed content it
  /// reorders embedded runs so rendering matches Unicode expectations.
  final String visualText;
}

/// Paragraph direction per UAX #9.
enum BidiDirection { ltr, rtl, mixed }

/// Analyzes and reorders bidirectional text using ICU4X (UAX #9).
class BidiTextService {
  BidiTextService._();

  static IcuBidi? _bidi;

  /// Lazily create the shared bidi analyzer.
  static IcuBidi get _analyzer => _bidi ??= IcuBidi();

  /// Analyze [text] and return its bidi properties plus visual reordering.
  ///
  /// Uses UAX #9 paragraph-level direction detection (BD16) to determine
  /// whether the text is LTR, RTL or mixed, and reorders runs into visual
  /// order for correct display.
  static BidiAnalysis analyze(String text) {
    if (text.isEmpty) {
      return const BidiAnalysis(
        text: '',
        isRtl: false,
        direction: BidiDirection.ltr,
        visualText: '',
      );
    }

    final analysis = _analyzer.analyze(text);
    final paragraph = analysis.paragraph(0);

    if (paragraph == null) {
      return BidiAnalysis(
        text: text,
        isRtl: false,
        direction: BidiDirection.ltr,
        visualText: text,
      );
    }

    final dir = switch (paragraph.direction) {
      IcuBidiDirection.ltr => BidiDirection.ltr,
      IcuBidiDirection.rtl => BidiDirection.rtl,
      IcuBidiDirection.mixed => BidiDirection.mixed,
    };

    // Reorder the whole paragraph into visual order. reorderLine takes
    // UTF-16 indices; for a single-paragraph analysis the range covers
    // the entire text.
    final visual = paragraph.reorderLine(0, paragraph.size) ?? text;

    return BidiAnalysis(
      text: text,
      isRtl: dir == BidiDirection.rtl || dir == BidiDirection.mixed,
      direction: dir,
      visualText: visual,
    );
  }

  /// Whether [locale]'s default direction is right-to-left.
  ///
  /// Uses CLDR locale data (e.g. 'ar' -> true, 'en' -> false).
  static bool isLocaleRtl(String locale) {
    return IcuLocaleDirectionality().isRtl(locale);
  }

  /// Reorder a single line of text into visual order per UAX #9.
  ///
  /// Useful for rendering individual RSVP words that contain mixed
  /// direction content (e.g. an Arabic word with embedded digits).
  static String reorderLine(String text) {
    if (text.isEmpty) return text;
    final analysis = _analyzer.analyze(text);
    final paragraph = analysis.paragraph(0);
    if (paragraph == null) return text;
    return paragraph.reorderLine(0, paragraph.size) ?? text;
  }
}
