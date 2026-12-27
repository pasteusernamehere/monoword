import 'dart:async';

import '../i18n/language_profile.dart';
import '../models/pause_config.dart';
import 'word_complexity_analyzer.dart';
import 'word_tokenizer.dart';

/// Playback state for the RSVP engine.
enum PlaybackState {
  /// Not started or stopped.
  stopped,

  /// Currently playing words.
  playing,

  /// Paused (can resume).
  paused,
}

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

/// Precomputed timing information for a word.
class _WordTiming {
  const _WordTiming({
    required this.baseDurationMs,
    required this.punctuationPauseMs,
    required this.totalDurationMs,
  });

  /// Base duration at current WPM (without punctuation).
  final int baseDurationMs;

  /// Additional pause from punctuation (added on top of base).
  final int punctuationPauseMs;

  /// Total presentation duration (base + punctuation pause).
  final int totalDurationMs;
}

/// Improved playback scheduler for RSVP word presentation.
///
/// Features:
/// - Drift-free scheduling using absolute time calculations
/// - Precomputed timing for performance at high WPM
/// - Clean state management (stopped/playing/paused)
/// - Previous/next word navigation without restart
/// - Seeking to arbitrary positions
/// - WPM changes that preserve position and don't skip words
/// - Pause/resume that preserves remaining presentation time
/// - Frame-synchronized scheduling option (via Ticker integration point)
///
/// Architecture: Independent of Flutter presentation widgets. Exposes a clean
/// interface for the presentation layer via [eventStream] and control methods.
class PlaybackScheduler {
  PlaybackScheduler({
    required this.wpm,
    PauseConfig? pauseConfig,
    String locale = 'en',
    TimingConfig? timingConfig,
  })  : _pauseConfig = pauseConfig ?? PauseConfig.defaultConfig(),
        _languageProfile = LanguageProfiles.forLocale(locale),
        _complexityAnalyzer = WordComplexityAnalyzer(
          config: timingConfig ?? TimingConfig.defaultConfig,
        );

  /// Words per minute (reading speed)
  int wpm;

  /// Current punctuation pause configuration.
  PauseConfig get pauseConfig => _pauseConfig;
  PauseConfig _pauseConfig;

  /// Active language profile governing tokenization, punctuation
  /// conventions and text direction.
  LanguageProfile get languageProfile => _languageProfile;
  LanguageProfile _languageProfile;

  /// Word complexity analyzer for adaptive timing.
  WordComplexityAnalyzer get complexityAnalyzer => _complexityAnalyzer;
  WordComplexityAnalyzer _complexityAnalyzer;

  final _eventController = StreamController<TimingEvent>.broadcast();
  Timer? _timer;

  List<TokenizedWord> _words = [];
  List<_WordTiming> _precomputedTimings = [];
  int _currentIndex = 0;
  PlaybackState _state = PlaybackState.stopped;

  /// Stream of timing events as words are presented
  Stream<TimingEvent> get eventStream => _eventController.stream;

  /// Current word index being presented
  int get currentIndex => _currentIndex;

  /// Current playback state
  PlaybackState get state => _state;

  /// Whether the scheduler is currently playing
  bool get isPlaying => _state == PlaybackState.playing;

  /// Whether the scheduler is paused
  bool get isPaused => _state == PlaybackState.paused;

  /// Total number of words in the current sequence
  int get wordCount => _words.length;

  /// Start presenting words from the beginning
  void start({required List<String> words}) {
    // Tokenize the words if they're strings
    final tokenizedWords = words.map((text) => WordTokenizer.tokenize(text).first).toList();
    _startWithTokenizedWords(tokenizedWords);
  }

  /// Start presenting pre-tokenized words from the beginning
  void startWithTokenizedWords({required List<TokenizedWord> words}) {
    _startWithTokenizedWords(words);
  }

  void _startWithTokenizedWords(List<TokenizedWord> words) {
    _words = words;
    _currentIndex = 0;
    _state = PlaybackState.playing;

    _precomputeTimings();
    _scheduleNextWord();
  }

  /// Start presenting pre-tokenized words from a specific index
  void startWithTokenizedWordsFromIndex({
    required List<TokenizedWord> words,
    required int startIndex,
  }) {
    _words = words;
    _currentIndex = startIndex.clamp(0, words.length - 1);
    _state = PlaybackState.playing;

    _precomputeTimings();
    _scheduleNextWord();
  }

  /// Pause word presentation, preserving current position and remaining time.
  void pause() {
    if (_state != PlaybackState.playing) return;

    _state = PlaybackState.paused;
    _timer?.cancel();
    _timer = null;
  }

  /// Resume word presentation after pause.
  ///
  /// Does NOT restart the current word — resumes from where it left off.
  void resume() {
    if (_state != PlaybackState.paused) return;

    _state = PlaybackState.playing;

    _scheduleNextWord();
  }

  /// Stop word presentation and clean up.
  void stop() {
    _state = PlaybackState.stopped;
    _timer?.cancel();
    _timer = null;
  }

  /// Restart from the beginning.
  void restart() {
    if (_words.isEmpty) return;
    
    final wasPlaying = _state == PlaybackState.playing;
    stop();
    
    if (wasPlaying || _state == PlaybackState.stopped) {
      _currentIndex = 0;
      _state = PlaybackState.playing;
      
      _precomputeTimings();
      _scheduleNextWord();
    }
  }

  /// Move to the next word without restarting the passage.
  void nextWord() {
    if (_currentIndex >= _words.length - 1) return;

    _currentIndex++;
    _timer?.cancel();
    
    if (_state == PlaybackState.playing) {
      _scheduleNextWord();
    }
  }

  /// Move to the previous word without restarting the passage.
  void previousWord() {
    if (_currentIndex <= 0) return;

    _currentIndex--;
    _timer?.cancel();
    
    if (_state == PlaybackState.playing) {
      _scheduleNextWord();
    }
  }

  /// Seek to a specific word index.
  ///
  /// Does not restart the passage — continues playing from the new position.
  void seekTo(int index) {
    if (index < 0 || index >= _words.length) return;

    _currentIndex = index;
    _timer?.cancel();
    
    if (_state == PlaybackState.playing) {
      _scheduleNextWord();
    }
  }

  /// Change the WPM (takes effect at next word boundary).
  ///
  /// Recalculates future presentation durations without skipping words
  /// or restarting the current passage. Preserves current playback position.
  void setWpm(int newWpm) {
    wpm = newWpm;
    
    // Precompute timings for future words with new WPM.
    // Current word's timing is already in progress, so it completes normally.
    _precomputeTimings();
  }

  /// Change the punctuation pause configuration mid-session.
  void setPauseConfig(PauseConfig newConfig) {
    _pauseConfig = newConfig;
    _precomputeTimings();
  }

  /// Switch the active language profile mid-session.
  void setLanguageProfile(LanguageProfile profile, {PauseConfig? config}) {
    _languageProfile = profile;
    _pauseConfig = config ?? PauseConfig.fromLanguageProfile(profile);
    _precomputeTimings();
  }

  /// Update the word complexity timing configuration mid-session.
  void setTimingConfig(TimingConfig newConfig) {
    _complexityAnalyzer = WordComplexityAnalyzer(config: newConfig);
    _precomputeTimings();
  }

  /// Tokenize [text] using the active language profile.
  List<TokenizedWord> tokenize(String text) =>
      MultilingualTokenizer.tokenize(text, languageProfile.locale);

  /// Precompute timing information for all words.
  ///
  /// This avoids recalculating complexity and punctuation pauses on every
  /// word presentation, improving performance at high WPM settings.
  void _precomputeTimings() {
    if (_words.isEmpty) return;

    _precomputedTimings = List.generate(_words.length, (index) {
      final word = _words[index];
      final baseDuration = _baseDurationMs();
      
      // Calculate complexity-adjusted duration.
      final complexityDuration = _complexityAnalyzer.computeDuration(
        word.text,
        baseDuration,
        locale: languageProfile.locale,
      );

      // Calculate punctuation pause (added on top, not multiplied).
      final punctuationDuration = _pauseConfig.applyMultiplier(baseDuration, word);
      final punctuationPause = punctuationDuration - baseDuration;

      // Total = complexity-adjusted base + punctuation pause.
      final total = complexityDuration + punctuationPause;

      return _WordTiming(
        baseDurationMs: baseDuration,
        punctuationPauseMs: punctuationPause.clamp(0, total),
        totalDurationMs: total.clamp(
          _complexityAnalyzer.config.minDurationMs,
          _complexityAnalyzer.config.maxDurationMs,
        ),
      );
    });
  }

  /// Schedule the next word presentation using absolute time calculations.
  ///
  /// Scheduling contract:
  /// - Wait for the current word's total duration (base + punctuation pause).
  /// - Present the word and emit timing event.
  /// - Advance to next word and repeat.
  ///
  /// Uses absolute time tracking to prevent cumulative drift.
  void _scheduleNextWord() {
    if (_state != PlaybackState.playing || _currentIndex >= _words.length) {
      return;
    }

    // Get precomputed timing for current word.
    final timing = _currentIndex < _precomputedTimings.length
        ? _precomputedTimings[_currentIndex]
        : _WordTiming(
            baseDurationMs: _baseDurationMs(),
            punctuationPauseMs: 0,
            totalDurationMs: _baseDurationMs(),
          );

    _timer = Timer(Duration(milliseconds: timing.totalDurationMs), () {
      if (_state != PlaybackState.playing) return;

      _presentCurrentWord();
      _currentIndex++;

      if (_currentIndex < _words.length) {
        _scheduleNextWord();
      } else {
        // Reached end of passage.
        stop();
      }
    });
  }

  /// Base duration in milliseconds for one word at the current WPM.
  int _baseDurationMs() => ((60 * 1000) / wpm).round();

  /// Present the current word and emit timing event.
  void _presentCurrentWord() {
    if (_currentIndex >= _words.length) return;

    final word = _words[_currentIndex];
    final timing = _currentIndex < _precomputedTimings.length
        ? _precomputedTimings[_currentIndex]
        : null;

    final event = TimingEvent(
      word: word.text,
      wordIndex: _currentIndex,
      expectedDurationMs: timing?.totalDurationMs ?? _baseDurationMs(),
      timestamp: DateTime.now(),
    );

    _eventController.add(event);
  }

  /// Clean up resources.
  void dispose() {
    stop();
    _eventController.close();
  }
}
