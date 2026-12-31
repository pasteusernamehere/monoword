/// How much longer than a plain word [word] takes to read, from 1 to 2.5.
///
/// Considers the kind of content, the syllables and the length. Punctuation
/// around the word is ignored: resting after it is a separate matter.
double wordComplexity(String word) {
  final bare = word.replaceAll(_outerPunctuation, '');
  if (bare.isEmpty) return 1;

  var multiplier = _contentMultiplier(word, bare);
  multiplier += (_syllables(bare) - 1) * 0.12;
  multiplier += ((bare.length - 7) / 12).clamp(0, 1) * 0.08;
  if (_commonWords.contains(bare.toLowerCase())) multiplier -= 0.15;
  return multiplier.clamp(1, 2.5);
}

final _outerPunctuation = RegExp(
  r'''^[\s"'“”‘’«»„‚(\[{¿¡—–]+|[\s.,!?;:"'“”‘’«»…)\]}—–]+$''',
);

final _digit = RegExp(r'\d');
final _url = RegExp(r'://|^www\.|\.(com|org|net)\b|^[^@\s]+@[^@\s]+\.\w{2,}$');
final _currency = RegExp(r'^[$€£¥₹₽]\s?\d');
final _time = RegExp(r'^\d{1,2}:\d{2}$');
final _date = RegExp(r'^(\d{4}-\d{2}-\d{2}|\d{2}([/-])\d{2}\2\d{4})$');
final _number = RegExp(r'^[+-]?\d+([.,]\d+)*$');
final _acronym = RegExp(r'^[A-Z]{2,}$');
final _abbreviation = RegExp(r'^[a-zA-Z]{1,4}\.$');

double _contentMultiplier(String word, String bare) {
  if (_url.hasMatch(bare.toLowerCase())) return 1.6;
  if (bare.contains(_digit)) {
    if (_date.hasMatch(bare)) return 1.5;
    if (_currency.hasMatch(bare) || _time.hasMatch(bare)) return 1.4;
    if (bare.endsWith('%') || _number.hasMatch(bare)) return 1.3;
  }
  if (_acronym.hasMatch(bare)) return 1.2;
  if (_abbreviation.hasMatch(word)) return 1.1;
  return 1;
}

final _cjkOrThai = RegExp('[\u0E00-\u0E7F\u3040-\u30FF\u3400-\u4DBF\u4E00-\u9FFF]');
final _vowels = RegExp('[aeiouyáéíóúàèìòùäëïöüâêîôûñ]+');

/// Estimates the syllables of a word, from 1 to 10.
int _syllables(String word) {
  // Each character is about one syllable.
  if (word.contains(_cjkOrThai)) return word.runes.length.clamp(1, 10);

  final lower = word.toLowerCase();
  var count = _vowels.allMatches(lower).length;
  // The final e is silent in words such as "make".
  if (count > 1 && RegExp('[^aeiouy]e\$').hasMatch(lower)) count--;
  return count.clamp(1, 10);
}

/// Frequent English words, recognized at a glance.
const _commonWords = {
  'the', 'be', 'to', 'of', 'and', 'a', 'in', 'that', 'have', 'i', //
  'it', 'for', 'not', 'on', 'with', 'he', 'as', 'you', 'do', 'at',
  'this', 'but', 'his', 'by', 'from', 'they', 'we', 'say', 'her',
  'she', 'or', 'an', 'will', 'my', 'one', 'all', 'would', 'there',
  'their', 'what', 'so', 'up', 'out', 'if', 'about', 'who', 'get',
  'which', 'go', 'me', 'when', 'make', 'can', 'like', 'time', 'no',
  'just', 'him', 'know', 'take', 'people', 'into', 'year', 'your',
  'good', 'some', 'could', 'them', 'see', 'other', 'than', 'then',
  'now', 'look', 'only', 'come', 'its', 'over', 'think', 'also',
  'back', 'after', 'use', 'two', 'how', 'our', 'work', 'first',
  'well', 'way', 'even', 'new', 'want', 'because', 'any', 'these',
  'give', 'day', 'most', 'us', 'is', 'are', 'was', 'were', 'been',
  'has', 'had', 'did', 'does', 'said', 'done', 'got', 'may', 'might',
  'must', 'shall', 'should', 'each', 'every', 'both', 'few', 'more',
  'much', 'many', 'such', 'own', 'same', 'too', 'very',
};
