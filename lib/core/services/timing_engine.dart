import 'dart:async';

import '../i18n/language_profile.dart';
import '../models/pause_config.dart';
import 'word_complexity_analyzer.dart';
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
  TimingEngine({
    required this.wpm,
    PauseConfig? pauseConfig,
    String locale = 'en',
    TimingConfig? timingConfig,
  })  : pauseConfig = pauseConfig ?? PauseConfig.defaultConfig(),
        languageProfile = LanguageProfiles.forLocale(locale),
        complexityAnalyzer = WordComplexityAnalyzer(
          config: timingConfig ?? TimingConfig.defaultConfig,
        );

  /// Words per minute (reading speed)
  int wpm;

  /// Current punctuation pause configuration.
  ///
  /// Mutable so settings changes can take effect mid-session without
  /// recreating the engine (see [setPauseConfig]).
  PauseConfig pauseConfig;

  /// Active language profile governing tokenization, punctuation
  /// conventions and text direction.
  LanguageProfile languageProfile;

  /// Word complexity analyzer for adaptive timing.
  ///
  /// Computes per-word duration adjustments based on length, syllables,
  /// and content type. Punctuation pauses are added SEPARATELY so they
  /// are never multiplied by word complexity.
  WordComplexityAnalyzer complexityAnalyzer;
  final _eventController = StreamController<TimingEvent>.broadcast();
  final _completionController = StreamController<void>.broadcast();
  Timer? _timer;

  List<TokenizedWord> _words = [];
  int _currentIndex = 0;
  bool _isRunning = false;
  bool _isPaused = false;

  DateTime? _pauseStartTime;

  /// Stream of timing events as words are presented
  Stream<TimingEvent> get eventStream => _eventController.stream;

  /// Emits once the last word has been shown for its full duration.
  Stream<void> get completions => _completionController.stream;

  /// Current word index being presented
  int get currentIndex => _currentIndex;

  /// Start presenting words from the beginning
  void start({required List<String> words}) {
    // Tokenize the words if they're strings, filtering out empty strings
    _words = words
        .where((text) => text.isNotEmpty)
        .map((text) => WordTokenizer.tokenize(text).firstOrNull)
        .whereType<TokenizedWord>()
        .toList();
    
    if (_words.isEmpty) return;
    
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
    if (words.isEmpty) return;

    _timer?.cancel();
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

  /// Switch the active language profile mid-session.
  ///
  /// Updates [languageProfile] and adopts its default multipliers unless a
  /// caller-supplied config overrides them. Takes effect at the next word
  /// boundary for timing; already-presented words are unaffected.
  void setLanguageProfile(LanguageProfile profile, {PauseConfig? config}) {
    languageProfile = profile;
    pauseConfig = config ?? PauseConfig.fromLanguageProfile(profile);
  }

  /// Update the word complexity timing configuration mid-session.
  ///
  /// Takes effect at the next word boundary. Pass [TimingConfig] with
  /// `enabled: false` to disable complexity-based timing entirely.
  void setTimingConfig(TimingConfig newConfig) {
    complexityAnalyzer = WordComplexityAnalyzer(config: newConfig);
  }

  /// Seek to a specific word index (for progress bar and navigation).
  ///
  /// Updates the current position without starting playback. If currently
  /// running, schedules the next word from the new position.
  void seekToWord(int wordIndex) {
    if (wordIndex < 0 || wordIndex >= _words.length) return;
    
    _currentIndex = wordIndex;
    
    // If running, reschedule from the new position
    if (_isRunning && !_isPaused) {
      _timer?.cancel();
      _scheduleNextWord();
    }
  }

  /// Tokenize [text] using the active language profile.
  ///
  /// Uses ICU word-break segmentation for scripts without whitespace
  /// (Japanese, Chinese, Thai) and attaches punctuation per the profile's
  /// conventions (opening marks attach forward, sentence-enders stay put).
  List<TokenizedWord> tokenize(String text) =>
      MultilingualTokenizer.tokenize(text, languageProfile.locale);

  /// Schedule the next word presentation using absolute time calculations.
  ///
  /// Scheduling contract (important for perceived pause placement):
  /// - The timer waits the CURRENT word's base duration, then presents it.
  /// - It then holds for the presented word's punctuation pause (the extra
  ///   time from ITS trailing punctuation) before presenting the next word.
  ///
  /// Net effect: word W is on screen for base + pause(W). A period on word N
  /// keeps word N on screen longer; the pause is never applied to the
  /// following word's own display time.
  void _scheduleNextWord() {
    if (!_isRunning || _isPaused || _currentIndex >= _words.length) {
      return;
    }

    // Wait for the current word's base duration, then present it.
    final baseDuration = _baseDurationMs();

    _timer = Timer(Duration(milliseconds: baseDuration), () {
      if (!_isRunning || _isPaused) return;

      _presentCurrentWord();
      final presentedIndex = _currentIndex;
      _currentIndex++;

      // Hold for the presented word's punctuation pause only (its full
      // duration minus the base already waited above). This keeps the
      // punctuated word on screen longer instead of delaying the next
      // word's own display time.
      final fullDuration = _calculateDurationForIndex(presentedIndex);
      final isLastWord = _currentIndex >= _words.length;
      // No next word follows the last one, so it gets its full time here.
      final holdMs = isLastWord ? fullDuration : fullDuration - baseDuration;

      if (holdMs > 0) {
        _timer = Timer(Duration(milliseconds: holdMs), _afterHold);
      } else {
        _afterHold();
      }
    });
  }

  void _afterHold() {
    if (!_isRunning || _isPaused) return;
    if (_currentIndex < _words.length) {
      _scheduleNextWord();
    } else {
      stop();
      _completionController.add(null);
    }
  }

  /// Base duration in milliseconds for one word at the current WPM.
  int _baseDurationMs() => ((60 * 1000) / wpm).round();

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

  /// Calculate duration for the current word based on WPM and punctuation.
  int _calculateDuration() => _calculateDurationForIndex(_currentIndex);

  /// Calculate the full presentation duration for the word at [index].
  ///
  /// Formula (per Phase 5 spec):
  ///   WordDuration = BaseInterval × ComplexityMultiplier
  ///   TotalPresentationCycle = WordDuration + PunctuationPause
  ///
  /// Punctuation pauses are NOT multiplied by word complexity — they are
  /// added on top of the complexity-adjusted base duration. This prevents
  /// a long word with a period from getting an excessive penalty.
  int _calculateDurationForIndex(int index) {
    final baseDuration = _baseDurationMs();

    if (index < 0 || index >= _words.length) return baseDuration;

    final word = _words[index];

    // Step 1: Apply word complexity to get the complexity-adjusted duration.
    // This is BaseInterval × ComplexityMultiplier, clamped to min/max.
    final complexityDuration = complexityAnalyzer.computeDuration(
      word.text,
      baseDuration,
      locale: languageProfile.locale,
    );

    // Step 2: Determine the punctuation pause for this word.
    // The pause is the EXTRA time beyond the base interval that punctuation
    // adds. We compute it from the PauseConfig applied to the BASE duration
    // (not the complexity-adjusted duration) so complexity and punctuation
    // are independent.
    final punctuationDuration = pauseConfig.applyMultiplier(baseDuration, word);
    final punctuationPause = punctuationDuration - baseDuration;

    // Step 3: Total = complexity-adjusted base + punctuation pause.
    // If the word has no punctuation, pause is 0 and total = complexityDuration.
    final total = complexityDuration + punctuationPause;

    return total.clamp(
      complexityAnalyzer.config.minDurationMs,
      complexityAnalyzer.config.maxDurationMs,
    );
  }

  /// Clean up resources
  void dispose() {
    stop();
    _eventController.close();
    _completionController.close();
  }
}
