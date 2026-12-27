# Multilingual & International Punctuation Support

RSVP Reader supports language-specific punctuation conventions, word segmentation,
pause timing, ORP placement strategies, and text direction for 11 languages.

## Architecture

All language-specific behavior lives in **language profiles** (`lib/core/i18n/language_profile.dart`).
The engine never branches on language directly — it asks the active profile.

A `LanguageProfile` defines:

| Aspect | Type | Purpose |
|--------|------|---------|
| Tokenization strategy | `SegmentationStrategy` | Whitespace split vs ICU4X ML word-break |
| Sentence segmentation | (via ICU) | Locale-aware sentence boundaries |
| Punctuation conventions | `List<PunctuationRule>` | Character → role + pause multiplier |
| Timing overrides | multiplier fields | Per-language comma/period/?/! multipliers |
| ORP strategy | `OrpStrategy` | Latin percentage vs centered (CJK/Thai) |
| Text direction | `TextDirection` | LTR or RTL |

### Key components

- **`LanguageProfiles`** — registry of all 11 profiles; `forLocale(locale)` resolves
  BCP-47 tags with primary-subtag fallback (`en-US` → `en`), defaulting to English.
- **`LanguageDetector`** — script-based detection (kana forces Japanese, Han-dominant
  → Chinese, etc.) for mixed-language documents.
- **`MultilingualTokenizer`** — tokenizes using the active profile: ICU word-break for
  spaceless scripts, whitespace split otherwise. Opening punctuation (¿, ¡, 「, (),
  guillemets) attaches *forward* to the next word; sentence-enders stay with the
  preceding word.
- **`BidiTextService`** (`lib/core/i18n/bidi_text_service.dart`) — UAX #9 bidi analysis
  and visual reordering via ICU4X, for correct Arabic/mixed-direction rendering.
- **`OrpCalculator.calculateForProfile(word, profile)`** — script-aware ORP: Latin
  percentage heuristic vs grapheme-cluster-centered placement for CJK/Thai.
- **`PauseConfig.fromLanguageProfile(profile)`** — bridges language multipliers into
  the existing pause application logic.

## Supported languages

### English (`en`)
Standard punctuation, contractions (apostrophes don't create pauses), abbreviations,
quotation marks. Whitespace segmentation. LTR. Latin-percentage ORP.

### French (`fr`)
Guillemets « » recognized as opening/closing quotes. Question/exclamation marks with
French spacing still end sentences. Colons and semicolons. Non-breaking spaces handled
by the tokenizer's whitespace split.

### Spanish (`es`)
Opening question marks ¿ and exclamation marks ¡ are **opening punctuation — they never
introduce a pause**. Closing ? and ! determine the sentence-ending pause. Accented
characters (á, é, í, ó, ú, ñ) tokenize correctly.

### German (`de`)
German quotation marks „ (opening) and “ (closing, per German convention where the
bottom quote closes). Compound words stay as single tokens. Umlauts (ä, ö, ü) and ß
tokenize correctly.

### Italian (`it`) and Portuguese (`pt`)
Accented characters (à, è, é, ì, ò, ù, ç, ã, õ), apostrophes stay attached to words
(com'è, l'ambiente). Share common Latin punctuation rules.

### Japanese (`ja`)
Full stop 。, ideographic comma 、, corner brackets 「」『』, full-width parentheses （）,
full-width ？ and ！. **ICU4X ML word segmentation** — no whitespace needed. Centered ORP.

### Chinese (`zh`)
Full stop 。, full-width comma ，, enumeration comma 、, ？, ！, full-width curly quotes.
**ICU4X word segmentation** recovers words from spaceless text. Centered ORP.

### Arabic (`ar`)
Arabic comma ،, semicolon ؛, question mark ؟. **RTL text direction** — the reader wraps
display in `Directionality(textDirection: TextDirection.rtl)`. Bidi analysis via
`BidiTextService` handles mixed Arabic/Latin content per UAX #9.

### Hindi / Indic (`hi`)
Danda । and double danda ॥ recognized as sentence-enders (period role) so they apply
the sentence-ending pause. Devanagari script detection.

### Thai (`th`)
**ICU4X ML word segmentation** — whitespace does not identify word boundaries. Centered
ORP with grapheme-cluster awareness.

## Punctuation timing rules

- **Opening punctuation never adds a pause.** ¿, ¡, 「, （, «, „ all have
  `pauseMultiplier: 1.0` and classify as opening roles.
- **Closing punctuation after a sentence-ender does not double-pause.** `word."` →
  one period pause, not period + quote.
- **Combined marks yield one role.** `?!` → question (not two pauses).
- Each language can override comma/period/?/!/paragraph/semicolon/colon multipliers
  via its profile; `PauseConfig.fromLanguageProfile` adopts them.

## ORP strategies

| Strategy | Used by | Behavior |
|----------|---------|----------|
| `latinPercentage` | en, fr, es, de, it, pt, ar, hi | Fixed % from left edge (existing RSVP heuristic) |
| `centered` | ja, zh, th | Visual center of grapheme clusters — left-edge recognition bias does not apply to these scripts |

The centered strategy counts **grapheme clusters**, so combining marks (decomposed
accents, niqqud, Arabic diacritics, Devanagari matras) and full-width characters are
not split mid-cluster. Trailing punctuation (including CJK 。、？！, Arabic ،؛؟, danda
।॥, ellipsis …) is stripped before calculation.

## Bidirectional text

`BidiTextService.analyze(text)` returns paragraph direction (LTR/RTL/mixed) and visual
reordered text per UAX #9. The reader widget wraps RTL content in Flutter
`Directionality`. Mixed Arabic/Latin runs are reordered so embedded Latin words and
numbers display correctly within Arabic sentences.

## Known limitations

1. **Korean**: No dedicated profile or postcard. Korean text falls back to the English
   profile (whitespace segmentation is wrong for Hangul without spaces). Adding a
   `ko` profile + postcard is straightforward but was out of scope.
2. **Japanese/Chinese disambiguation**: Kana presence forces Japanese; Han-only text is
   treated as Chinese. Classical Chinese or Japanese without kana will be misdetected.
3. **Thai segmentation quality**: ICU4X ML segmentation is good but not perfect for
   all Thai text (ambiguous word boundaries exist even for native speakers).
4. **Sentence segmentation in profiles**: The profile architecture supports a sentence
   segmentation strategy field, but the engine currently tokenizes at word level;
   sentence-boundary detection uses ICU's sentence segmenter where needed.
5. **Arabic diacritics in ORP**: Combining marks are cluster-aware, but fully vocalized
   Arabic text has many clusters per word, shifting the centered ORP. Latin-percentage
   is used for Arabic (it is not in the centered group), so this is moot in practice.
6. **RTL in the full reader UI**: `OrpWordDisplay` honors profile direction; other
   reader screens (chapter lists, settings) remain LTR-only. Full app-wide RTL layout
   is future work.
7. **ICU data size**: Lean binary (~3MB) + per-locale postcards (~31KB each). Only the
   11 supported locales ship postcards; other locales fall back to `und` data or the
   English profile.

## Testing

- `test/unit/multilingual_support_test.dart` — 65 tests: every language's punctuation
  rules, segmentation, detection, mixed-language documents, timing overrides.
- `test/unit/multilingual_orp_bidi_test.dart` — 25 tests: ORP strategies per script,
  grapheme-cluster centering, bidi analysis/reordering, engine profile wiring,
  language-specific pause timing (Japanese 。, Spanish ¿/?, Hindi ।).

Run with:
```bash
flutter test test/unit/multilingual_support_test.dart test/unit/multilingual_orp_bidi_test.dart
```
