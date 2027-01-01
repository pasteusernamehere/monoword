import 'dart:async';

import '../models/pause_config.dart';
import '../models/tokenized_word.dart';
import 'word_complexity.dart';

/// Presents words one after another at a reading speed.
class TimingEngine {
  TimingEngine({
    this.wpm = 300,
    this.pauses = const PauseConfig(),
    required this.onWord,
    required this.onFinished,
  });

  /// Words per minute. Changes apply from the next word on.
  int wpm;

  /// Extra time for punctuation. Changes apply from the next word on.
  PauseConfig pauses;

  /// Called with the index of each word when it is to be shown.
  final void Function(int index) onWord;

  /// Called when the last word has been shown for its full time.
  final void Function() onFinished;

  Timer? _timer;

  /// Shows [words] beginning with the one at index [from], until [stop].
  void start(List<TokenizedWord> words, {int from = 0}) {
    stop();
    _present(words, from);
  }

  void stop() => _timer?.cancel();

  void _present(List<TokenizedWord> words, int index) {
    if (index >= words.length) return onFinished();

    // Scheduled before the callback, so that the callback may stop playback.
    _timer = Timer(durationOf(words[index]), () => _present(words, index + 1));
    onWord(index);
  }

  Duration durationOf(TokenizedWord word) =>
      wordDuration(word, wpm: wpm, pauses: pauses);
}

/// How long [word] stays on screen at a speed of [wpm] words per minute.
///
/// The rest after punctuation is added to the time for reading the word, not
/// multiplied with it: a long word needs no longer rest than a short one.
Duration wordDuration(
  TokenizedWord word, {
  required int wpm,
  required PauseConfig pauses,
}) {
  final base = Duration.microsecondsPerMinute / wpm;
  final rest = pauses.multiplierFor(word) - 1;
  return Duration(
    microseconds: (base * (wordComplexity(word.text) + rest)).round(),
  );
}
