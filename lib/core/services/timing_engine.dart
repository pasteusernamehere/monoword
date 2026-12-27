import 'dart:async';

import '../models/pause_config.dart';
import 'word_tokenizer.dart';

/// Represents a timing event when a word is presented.
class TimingEvent {
  const TimingEvent({
    required this.word,
    required this.wordIndex,
    required this.expectedDurationMs,
    required this.timestamp,
  });

  /// The word being presented
  final String word;

  /// Index of the word in the sequence
  final int wordIndex;

  /// Expected duration for this word in milliseconds
  final int expectedDurationMs;

  /// Actual timestamp when this event was emitted
  final DateTime timestamp;

  @override
  String toString() =>
      'TimingEvent(word: $word, index: $wordIndex, duration: ${expectedDurationMs}ms)';
}

/// Timing engine for RSVP word presentation with drift-free scheduling.
///
/// Uses absolute time calculations instead of chained delays to prevent
/// cumulative timing errors during extended reading sessions.
class TimingEngine {
  TimingEngine({required this.wpm, PauseConfig? pauseConfig})
    : pauseConfig = pauseConfig ?? PauseConfig.defaultConfig();

  /// Words per minute (reading speed)
  int wpm;

  /// Current punctuation pause configuration.
  ///
  /// Mutable so settings changes can take effect mid-session without
  /// recreating the engine (see [setPauseConfig]).
  PauseConfig pauseConfig;
  final _eventController = StreamController<TimingEvent>.broadcast();
  Timer? _timer;

  List<TokenizedWord> _words = [];
  int _currentIndex = 0;
  bool _isRunning = false;
  bool _isPaused = false;

  DateTime? _pauseStartTime;

  /// Stream of timing events as words are presented
  Stream<TimingEvent> get eventStream => _eventController.stream;

  /// Current word index being presented
  int get currentIndex => _currentIndex;

  /// Start presenting words from the beginning
  void start({required List<String> words}) {
    // Tokenize the words if they're strings
    _words = words.map((text) => WordTokenizer.tokenize(text).first).toList();
    _currentIndex = 0;
    _isRunning = true;
    _isPaused = false;

    _scheduleNextWord();
  }

  /// Start presenting pre-tokenized words from the beginning
  void startWithTokenizedWords({required List<TokenizedWord> words}) {
    _words = words;
    _currentIndex = 0;
    _isRunning = true;
    _isPaused = false;

    _scheduleNextWord();
  }

  /// Start presenting pre-tokenized words from a specific index
  void startWithTokenizedWordsFromIndex({
    required List<TokenizedWord> words,
    required int startIndex,
  }) {
    _words = words;
    _currentIndex = startIndex.clamp(0, words.length - 1);
    _isRunning = true;
    _isPaused = false;

    _scheduleNextWord();
  }

  /// Pause word presentation
  void pause() {
    if (!_isRunning || _isPaused) return;

    _isPaused = true;
    _pauseStartTime = DateTime.now();
    _timer?.cancel();
  }

  /// Resume word presentation after pause
  void resume() {
    if (!_isRunning || !_isPaused) return;

    _isPaused = false;
    if (_pauseStartTime != null) {
      _pauseStartTime = null;
    }

    _scheduleNextWord();
  }

  /// Stop word presentation and clean up
  void stop() {
    _isRunning = false;
    _isPaused = false;
    _timer?.cancel();
    _timer = null;
  }

  /// Change the WPM (takes effect at next word boundary)
  void setWpm(int newWpm) {
    wpm = newWpm;
  }

  /// Change the punctuation pause configuration mid-session.
  ///
  /// Takes effect at the next word boundary, since duration is calculated
  /// per-word in [_calculateDuration]. No timer rescheduling is needed.
  void setPauseConfig(PauseConfig newConfig) {
    pauseConfig = newConfig;
  }

  /// Schedule the next word presentation using absolute time calculations
  void _scheduleNextWord() {
    if (!_isRunning || _isPaused || _currentIndex >= _words.length) {
      return;
    }

    final durationMs = _calculateDuration();

    _timer = Timer(Duration(milliseconds: durationMs), () {
      _presentCurrentWord();
      _currentIndex++;

      if (_currentIndex < _words.length) {
        _scheduleNextWord();
      }
    });
  }

  /// Present the current word and emit timing event
  void _presentCurrentWord() {
    if (_currentIndex >= _words.length) return;

    final word = _words[_currentIndex];
    final event = TimingEvent(
      word: word.text,
      wordIndex: _currentIndex,
      expectedDurationMs: _calculateDuration(),
      timestamp: DateTime.now(),
    );

    _eventController.add(event);
  }

  /// Calculate duration for the current word based on WPM and punctuation
  int _calculateDuration() {
    // Base duration: (60 * 1000) / wpm milliseconds per word
    final baseDuration = ((60 * 1000) / wpm).round();

    if (_currentIndex >= _words.length) return baseDuration;

    final word = _words[_currentIndex];

    // Apply pause config multipliers
    return pauseConfig.applyMultiplier(baseDuration, word);
  }

  /// Clean up resources
  void dispose() {
    stop();
    _eventController.close();
  }
}
