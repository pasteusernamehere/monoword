# ORP (Optimal Recognition Point) Implementation

This document describes the ORP calculation and presentation system in RSVP Reader, including Unicode support, RTL handling, and configuration options.

## Overview

The Optimal Recognition Point (ORP) is the character position that remains fixed during RSVP (Rapid Serial Visual Presentation) reading. Readers focus on this single point while words change around it, reducing eye movement and improving reading speed.

## ORP Calculation Strategies

### 1. Latin Percentage Strategy (`OrpStrategy.latinPercentage`)

Used for Latin-script languages (English, French, Spanish, German, Italian, Portuguese, Arabic, Hindi).

**Algorithm:**
- Words ≤ 3 characters: center (`length ~/ 2`)
- Words 4-5 characters: ~40% from left (`length * 0.4`)
- Words 6-7 characters: ~45% from left (`length * 0.45`)
- Words 8-9 characters: ~38% from left (`length * 0.38`)
- Words 10+ characters: ~37% from left (`length * 0.37`)

**Rationale:** Research on reading patterns shows that the optimal fixation point is slightly left of center for longer words, accounting for the way readers process word shapes.

### 2. Centered Strategy (`OrpStrategy.centered`)

Used for CJK (Chinese, Japanese, Korean) and Thai scripts.

**Algorithm:**
- Calculate the visual center of the grapheme clusters: `clusters.length ~/ 2`

**Rationale:** These scripts don't have the same left-edge recognition bias as Latin scripts. Each character is a morpheme/syllable, so the visual center works best for fixation.

### 3. Custom Position Strategy (`OrpStrategy.customPosition`)

Users can specify a focal position (0.0-1.0 from left) for personalized reading preferences.

**Algorithm:**
- `index = (clusters.length * focalPosition).round()`
- Clamped to valid range `[0, clusters.length - 1]`

## Unicode Support

### Grapheme Clusters

The ORP calculator uses **grapheme clusters** instead of UTF-16 code units to avoid splitting characters mid-cluster:

- **Combining marks**: Accented characters like "café" (decomposed as `e` + U+0301) are treated as one cluster
- **Variation selectors**: Emoji and CJK variation selectors extend the current cluster
- **Zero-width joiners**: ZWJ sequences (like family emoji) stay together
- **Hebrew niqqud**: Cantillation marks and vowel points group with their base letter
- **Arabic diacritics**: Fathatan, damma, kasra, etc. attach to preceding letters
- **Devanagari matras**: Vowel signs and anusvara group with consonants

**Example:**
```dart
// Decomposed "café" = 'cafe\u0301' (5 code units)
// But only 4 grapheme clusters: c, a, f, é
OrpCalculator.getGraphemeClusters('cafe\u0301').length; // 4
```

### Punctuation Stripping

Trailing punctuation is stripped before ORP calculation to ensure the focal point is based on the actual word length:

**Stripped punctuation:**
- Latin: `.,!?;:'"-)]}`
- CJK: `。、？！` (full stop, ideographic comma, question, exclamation)
- Arabic: `،؛؟` (Arabic comma, semicolon, question mark)
- Devanagari: `।॥` (danda, double danda)
- Ellipsis: `…`

**Example:**
```dart
// "end." -> strips "." -> calculates ORP on "end" (3 chars -> center = 1)
OrpCalculator.calculate('end.'); // 1
```

## RTL (Right-to-Left) Support

### Text Direction

The `OrpWordDisplay` widget wraps content in Flutter's `Directionality` widget based on the language profile:

```dart
final direction = languageProfile.isRtl
    ? ui.TextDirection.rtl
    : ui.TextDirection.ltr;

return Directionality(
  textDirection: direction,
  child: ...
);
```

**RTL languages:** Arabic, Hebrew (currently only Arabic has a profile)

### ORP Calculation for RTL

Arabic uses the `latinPercentage` strategy (not centered), but the calculation is based on grapheme clusters from left to right in the logical text order. Flutter's rendering engine handles the visual reversal for display.

## Configuration

### OrpConfig

The `OrpConfig` class provides comprehensive configuration:

```dart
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
```

**Properties:**
- `strategy`: ORP placement strategy (latinPercentage, centered, customPosition)
- `highlightEnabled`: Whether to highlight the ORP character
- `highlightColor`: Custom color for highlighting (null = theme primary)
- `fontFamily`: Font family for word display
- `fontSize`: Font size in pixels
- `alignment`: Word alignment (center, orpFixed, left, right)
- `focalPosition`: Custom focal position (0.0-1.0) for customPosition strategy
- `displayWidthFactor`: Display width as factor of available space (0.1-1.0)

### Word Alignment

```dart
enum WordAlignment {
  center,      // Center the word horizontally
  orpFixed,    // Align so ORP is at fixed position from left
  left,        // Left-align the word
  right,       // Right-align (for RTL languages)
}
```

## Performance Considerations

### Widget Rebuilds

The `OrpWordDisplay` widget is a `StatelessWidget` that rebuilds efficiently:

- ORP calculation is fast (O(n) where n = word length)
- Grapheme cluster splitting uses rune iteration (efficient)
- No unnecessary allocations in the build method
- RichText with TextSpans minimizes layout passes

### High WPM Support

At high reading speeds (500+ WPM), words change every 120ms or less. The ORP calculation and rendering must complete within this timeframe:

- Grapheme cluster calculation: ~0.1ms for typical words
- Widget rebuild: ~1-2ms
- Total overhead: well under the 120ms budget

**Optimization:** For extremely high WPM, consider pre-computing ORP indices during tokenization rather than per-frame.

## Testing

### Unit Tests (`test/unit/orp_calculator_test.dart`)

31 tests covering:
- Basic ORP calculation for various word lengths
- Unicode grapheme cluster handling (accented characters, CJK, Arabic)
- RTL support and text direction
- Configuration options
- Punctuation stripping
- Edge cases (empty words, single characters, very long words)
- Language profile strategies

### Widget Tests (`test/widget/orp_word_display_test.dart`)

19 tests covering:
- Basic rendering with different words
- Language profiles (English, Japanese, Arabic, Chinese, Thai)
- Configuration options (font size, highlighting, alignment)
- Unicode handling (accented characters, decomposed sequences, CJK punctuation)
- Performance (rebuilds, rapid word changes)

## Known Limitations

1. **Custom position strategy not fully implemented**: The `OrpStrategy.customPosition` is defined but the UI doesn't expose a slider for users to adjust it yet.

2. **ORP-fixed alignment is placeholder**: The `WordAlignment.orpFixed` option falls back to center alignment. True ORP-fixed alignment would require measuring text width and positioning accordingly.

3. **No font fallback chain**: If the specified font doesn't support a script, Flutter's default fallback is used. A more robust solution would specify a font fallback chain.

4. **Hebrew not yet supported**: Only Arabic has an RTL profile. Hebrew would need its own language profile with niqqud support.

5. **Korean not supported**: Korean (Hangul) would need its own profile and postcard for ICU segmentation.

## Future Enhancements

1. **User-adjustable focal position**: Add a slider in settings to let users customize their ORP position.

2. **True ORP-fixed alignment**: Measure text width and position the word so the ORP character is at a fixed screen position.

3. **Font fallback chains**: Specify multiple fonts to ensure script coverage (e.g., Noto Sans for CJK, Amiri for Arabic).

4. **Pre-computed ORP indices**: Calculate ORP during tokenization for high-WPM performance.

5. **Adaptive ORP based on word complexity**: Longer or more complex words might benefit from different ORP positions.

6. **Visual ORP indicator**: Optional visual marker (line, dot) at the ORP position to help new users calibrate their focus.

## References

- RSVP Reader timing model: `docs/TIMING_MODEL.md`
- Language profiles: `lib/core/i18n/language_profile.dart`
- ORP calculator: `lib/core/services/orp_calculator.dart`
- ORP display widget: `lib/features/reader/presentation/orp_word_display.dart`
