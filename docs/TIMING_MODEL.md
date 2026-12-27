# RSVP Timing Model

This document describes the presentation timing algorithm used by RSVP Reader, including word complexity analysis, punctuation pauses, and adaptive pacing considerations.

## Base Timing Formula

The nominal word interval is calculated from the target reading speed:

```
BaseInterval = 60000 / TargetWPM
```

Examples:
- 200 WPM = 300 ms per word
- 250 WPM = 240 ms per word
- 300 WPM = 200 ms per word (default)
- 400 WPM = 150 ms per word
- 500 WPM = 120 ms per word

## Word Complexity Analysis

Words receive additional presentation time based on linguistic complexity. The complexity multiplier is computed from multiple signals — never character count alone.

### Complexity Factors

1. **Word Length**: Words longer than a threshold (default: 7 characters) receive a linear penalty that increases with length. The penalty is capped to avoid excessive delays for very long words.

2. **Syllable Count**: Each syllable beyond the first adds a bonus to the multiplier. Syllable estimation uses:
   - Vowel-group counting for Latin-script languages (with silent trailing 'e' detection)
   - Character-count approximation for CJK and Thai scripts (each character ≈ one morpheme/syllable)

3. **Content Type**: Special content types receive fixed multipliers:
   - Numbers: 1.3x
   - Dates: 1.5x
   - Times: 1.4x
   - Currency: 1.4x
   - Percentages: 1.3x
   - Acronyms: 1.2x
   - URLs: 1.6x
   - Abbreviations: 1.1x

4. **Common Words**: High-frequency words (the, be, to, of, and, etc.) receive a reduction (default: 0.15) to keep them close to the base interval.

### Complexity Multiplier Calculation

```
multiplier = 1.0
multiplier *= contentTypeMultiplier
multiplier += lengthFactor × lengthPenaltyPerChar
multiplier += (syllables - 1) × syllableBonusPerSyllable
if (isCommonWord) multiplier -= commonWordReduction
multiplier = clamp(multiplier, 1.0, maxComplexityMultiplier)
```

The final multiplier is clamped to [1.0, 2.5] by default to prevent excessive penalties.

### Duration Computation

```
WordDuration = BaseInterval × ComplexityMultiplier
```

The result is clamped to [minDurationMs, maxDurationMs] (default: [80ms, 2000ms]).

## Punctuation Integration

Punctuation pauses are **added on top of** the complexity-adjusted duration, never multiplied by it. This prevents a long word with a period from getting an excessive penalty.

### Total Presentation Cycle

```
TotalPresentationCycle = WordDuration + PunctuationPause
```

Where:
- `WordDuration = BaseInterval × ComplexityMultiplier` (clamped)
- `PunctuationPause = PauseConfig.applyMultiplier(BaseInterval, word) - BaseInterval`

### Punctuation Pause Multipliers

Default multipliers (configurable via settings):
- Paragraph start: 3.0x
- Period: 2.0x
- Question/Exclamation: 1.8x (average of separate settings)
- Comma: 1.5x
- Semicolon: 1.6x
- Colon: 1.4x

The pause is the EXTRA time beyond the base interval. For example, a period on a 200ms base word adds 200ms (total 400ms), not 400ms × complexity.

### Example Calculation

Word: "extraordinarily." at 300 WPM (base = 200ms)
- Complexity: ~1.3 (long word, 6 syllables)
- WordDuration: 200 × 1.3 = 260ms
- PunctuationPause: 200 × 2.0 - 200 = 200ms (period multiplier)
- Total: 260 + 200 = 460ms

If punctuation were incorrectly multiplied by complexity: 200 × 1.3 × 2.0 = 520ms (wrong).

## Scheduling Model

The engine uses a display-before-emit scheduling model:

```
wait(BaseInterval) → emit(word[i]) → hold(PunctuationPause) → wait(BaseInterval) → emit(word[i+1]) → ...
```

Key properties:
- Word W is on screen for exactly `WordDuration(W)` before the next word replaces it.
- The punctuation pause keeps the punctuated word on screen longer; it never delays the following word's appearance.
- Timing uses absolute time calculations to prevent cumulative drift during extended sessions.

## Configuration

All timing parameters are configurable via `TimingConfig`:

```dart
const TimingConfig(
  enabled: true,                    // Enable/disable complexity timing
  lengthThreshold: 7,               // Characters before length penalty starts
  lengthPenaltyPerChar: 0.08,       // Multiplier per char beyond threshold
  syllableBonusPerSyllable: 0.12,   // Multiplier per syllable beyond first
  numberMultiplier: 1.3,
  dateMultiplier: 1.5,
  timeMultiplier: 1.4,
  currencyMultiplier: 1.4,
  percentageMultiplier: 1.3,
  acronymMultiplier: 1.2,
  urlMultiplier: 1.6,
  abbreviationMultiplier: 1.1,
  commonWordReduction: 0.15,        // Reduction for common words
  maxComplexityMultiplier: 2.5,     // Hard cap on multiplier
  minDurationMs: 80,                // Minimum presentation duration
  maxDurationMs: 2000,              // Maximum presentation duration
)
```

Punctuation multipliers are configured separately via `PauseConfig` and user settings.

## Adaptive Pacing Evaluation

### Considered Features

1. **Gradual Acceleration at Beginning**: Could ease readers into the session by starting slightly slower and ramping up to target WPM over the first few words.

2. **Gradual Deceleration at End**: Could slow down near the end of a passage to give readers time to process the conclusion.

3. **User-Selected Speed**: Already implemented — users can adjust WPM via settings and mid-session controls.

4. **Speed Changes During Playback**: Already supported — `setWpm()` takes effect at the next word boundary.

### Decision: Not Implemented Automatically

Per the Phase 5 spec: "Do not automatically increase reading speed based on unsupported assumptions about comprehension."

Adaptive pacing that changes speed without explicit user input would require:
- Real-time comprehension monitoring (not feasible with current technology)
- User feedback loops (adds UI complexity)
- Risk of frustrating users who prefer consistent timing

Instead, the engine provides:
- **User control**: WPM slider and mid-session speed changes
- **Complexity-based timing**: Words naturally get more time when they're harder, without changing the overall pace
- **Punctuation pauses**: Structural breaks are felt naturally

Users who want adaptive behavior can manually adjust speed during playback. Future work could add optional "auto-pilot" modes with explicit user opt-in and clear visual indicators when speed changes.

## Language-Specific Considerations

The timing model integrates with language profiles:
- **CJK/Thai scripts**: Syllable estimation uses character count (each character ≈ one morpheme)
- **Latin scripts**: Vowel-group counting with silent-e detection
- **Punctuation conventions**: Language profiles define which characters are sentence-enders, opening marks, etc.
- **Text direction**: RTL languages (Arabic) render correctly via Flutter's `Directionality` widget

## Testing

The timing model is verified by:
- `test/unit/word_complexity_analyzer_test.dart` (34 tests): Content classification, syllable estimation, multiplier calculation, duration computation
- `test/unit/timing_engine_complexity_test.dart` (7 tests): Engine integration, punctuation separation, min/max limits
- `test/unit/timing_engine_pause_config_test.dart`: Punctuation pause behavior (complexity disabled for isolation)
- `test/unit/timing_engine_pause_placement_test.dart`: Pause placement on correct word (complexity disabled for isolation)

## Known Limitations

1. **Syllable estimation is heuristic**: Vowel-group counting works well for English but may miscount in other languages. Dictionary-based syllabification would be more accurate but requires large data files.

2. **Common word list is English-only**: The common-word set contains ~150 high-frequency English words. Other languages fall back to no reduction.

3. **No proper noun detection**: Capitalized words mid-sentence are not automatically flagged as proper nouns. This would require part-of-speech tagging or named-entity recognition.

4. **Complex terminology not detected**: Domain-specific jargon (medical, legal, technical) is not recognized. A terminology database would be needed.

5. **Adaptive pacing is manual**: Speed changes require user input. Automatic adaptation based on reading behavior is not implemented (per spec).

## Future Enhancements

1. **Dictionary-based syllabification**: Use language-specific dictionaries for accurate syllable counts.
2. **Expanded common-word lists**: Add high-frequency words for all supported languages.
3. **Proper noun detection**: Integrate named-entity recognition to flag capitalized words.
4. **Terminology databases**: Support domain-specific vocabulary with pre-configured complexity scores.
5. **Optional adaptive modes**: User-opt-in automatic pacing with clear visual feedback.
