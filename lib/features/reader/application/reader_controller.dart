import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/timing_engine.dart';
import '../../../core/services/word_tokenizer.dart';

/// State for the reader controller.
class ReaderState {
  const ReaderState({
    required this.words,
    required this.currentIndex,
    required this.isPlaying,
    required this.wpm,
  });

  final List<TokenizedWord> words;
  final int currentIndex;
  final bool isPlaying;
  final int wpm;

  ReaderState copyWith({
    List<TokenizedWord>? words,
    int? currentIndex,
    bool? isPlaying,
    int? wpm,
  }) {
    return ReaderState(
      words: words ?? this.words,
      currentIndex: currentIndex ?? this.currentIndex,
      isPlaying: isPlaying ?? this.isPlaying,
      wpm: wpm ?? this.wpm,
    );
  }
}

/// Controller for managing RSVP reader state and navigation.
class ReaderController extends StateNotifier<ReaderState> {
  ReaderController({required List<String> words, int initialWpm = 300})
    : super(
        ReaderState(
          words: WordTokenizer.tokenize(words.join(' ')),
          currentIndex: 0,
          isPlaying: false,
          wpm: initialWpm,
        ),
      ) {
    _timingEngine = TimingEngine(wpm: initialWpm);
    _setupEventSubscription();
  }

  late TimingEngine _timingEngine;

  void _setupEventSubscription() {
    _timingEngine.eventStream.listen((event) {
      state = state.copyWith(currentIndex: event.wordIndex);
    });
  }

  /// Play or resume reading
  void play() {
    if (!state.isPlaying) {
      _timingEngine.startWithTokenizedWords(words: state.words);
      state = state.copyWith(isPlaying: true);
    }
  }

  /// Pause reading
  void pause() {
    if (state.isPlaying) {
      _timingEngine.pause();
      state = state.copyWith(isPlaying: false);
    }
  }

  /// Toggle play/pause
  void togglePlayPause() {
    if (state.isPlaying) {
      pause();
    } else {
      play();
    }
  }

  /// Move to the next word
  void nextWord() {
    if (state.currentIndex < state.words.length - 1) {
      final newIndex = state.currentIndex + 1;
      state = state.copyWith(currentIndex: newIndex);
      _timingEngine.stop();
      _timingEngine.startWithTokenizedWords(
        words: state.words.skip(newIndex).toList(),
      );
      if (state.isPlaying) {
        _timingEngine.resume();
      }
    }
  }

  /// Move to the previous word
  void previousWord() {
    if (state.currentIndex > 0) {
      final newIndex = state.currentIndex - 1;
      state = state.copyWith(currentIndex: newIndex);
      _timingEngine.stop();
      _timingEngine.startWithTokenizedWords(
        words: state.words.skip(newIndex).toList(),
      );
      if (state.isPlaying) {
        _timingEngine.resume();
      }
    }
  }

  /// Skip forward by N words (default: 10)
  void skipForward([int words = 10]) {
    final newIndex = (state.currentIndex + words).clamp(
      0,
      state.words.length - 1,
    );
    state = state.copyWith(currentIndex: newIndex);
    _timingEngine.stop();
    _timingEngine.startWithTokenizedWords(
      words: state.words.skip(newIndex).toList(),
    );
    if (state.isPlaying) {
      _timingEngine.resume();
    }
  }

  /// Skip backward by N words (default: 10)
  void skipBackward([int words = 10]) {
    final newIndex = (state.currentIndex - words).clamp(
      0,
      state.words.length - 1,
    );
    state = state.copyWith(currentIndex: newIndex);
    _timingEngine.stop();
    _timingEngine.startWithTokenizedWords(
      words: state.words.skip(newIndex).toList(),
    );
    if (state.isPlaying) {
      _timingEngine.resume();
    }
  }

  /// Restart from the beginning
  void restart() {
    state = state.copyWith(currentIndex: 0);
    _timingEngine.stop();
    _timingEngine.startWithTokenizedWords(words: state.words);
    if (!state.isPlaying) {
      _timingEngine.pause();
    }
  }

  /// Change the reading speed
  void setWpm(int newWpm) {
    state = state.copyWith(wpm: newWpm);
    _timingEngine.setWpm(newWpm);
  }

  @override
  void dispose() {
    _timingEngine.dispose();
    super.dispose();
  }
}

/// Provider for the reader controller.
final readerControllerProvider =
    StateNotifierProvider.family<ReaderController, ReaderState, List<String>>(
      (ref, words) => ReaderController(words: words),
    );
