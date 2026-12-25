/// Calculates the Optimal Recognition Point (ORP) for a word.
/// 
/// The ORP is the character position that remains fixed during RSVP reading,
/// allowing readers to focus on a single point on the screen while words change.
class OrpCalculator {
  /// Calculate the ORP character index for a given word.
  /// 
  /// The algorithm uses different strategies based on word length:
  /// - 1-3 chars: center (length // 2)
  /// - 4-7 chars: approximately 40-50% from left
  /// - 8+ chars: approximately 37-40% from left
  /// 
  /// Trailing punctuation is stripped before calculation to ensure
  /// consistent positioning regardless of punctuation.
  static int calculate(String word) {
    if (word.isEmpty) return 0;
    
    // Strip trailing punctuation for length calculation
    final cleanWord = _stripTrailingPunctuation(word);
    final length = cleanWord.length;
    
    if (length == 0) return 0;
    
    // Apply different strategies based on word length
    if (length <= 3) {
      // Short words: use center
      return length ~/ 2;
    } else if (length <= 5) {
      // Short-medium words: approximately 40% from left
      return (length * 0.4).round();
    } else if (length <= 7) {
      // Medium words: slightly more than center
      return ((length * 0.45)).round();
    } else if (length <= 9) {
      // Longer words: approximately 38% from left
      return (length * 0.38).round();
    } else {
      // Long words: approximately 37% from left
      return (length * 0.37).round();
    }
  }
  
  /// Strip trailing punctuation from a word.
  /// 
  /// Removes common punctuation marks from the end of the word
  /// to ensure ORP calculation is based on the actual word length.
  static String _stripTrailingPunctuation(String word) {
    const punctuation = '.,!?;:\'"-)]}';
    int endIndex = word.length;
    
    // Remove trailing punctuation characters
    while (endIndex > 0 && punctuation.contains(word[endIndex - 1])) {
      endIndex--;
    }
    
    return word.substring(0, endIndex);
  }
}
