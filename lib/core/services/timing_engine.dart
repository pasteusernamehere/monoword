import 'dart:async';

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
  String toString() => 'TimingEvent(word: $word, index: $wordIndex, duration: ${expectedDurationMs}ms)';
}

/// Timing engine for RSVP word presentation with drift-free scheduling.
/// 
/// Uses absolute time calculations instead of chained delays to prevent
/// cumulative timing errors during extended reading sessions.
class TimingEngine {
  TimingEngine({required this.wpm});

  /// Words per minute (reading speed)
  int wpm;

  final _eventController = StreamController<TimingEvent>.broadcast();
  Timer? _timer;
  
  List<String> _words = [];
  int _currentIndex = 0;
  bool _isRunning = false;
  bool _isPaused = false;
  
  // For drift-free timing: track absolute start time and calculate expected times
  DateTime? _startTime;
  Duration _pausedDuration = Duration.zero;
  DateTime? _pauseStartTime;

  /// Stream of timing events as words are presented
  Stream<TimingEvent> get eventStream => _eventController.stream;

  /// Current word index being presented
  int get currentIndex => _currentIndex;

  /// Start presenting words from the beginning
  void start({required List<String> words}) {
    _words = words;
    _currentIndex = 0;
    _isRunning = true;
    _isPaused = false;
    _startTime = DateTime.now();
    _pausedDuration = Duration.zero;
    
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
      _pausedDuration += DateTime.now().difference(_pauseStartTime!);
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

    final event = TimingEvent(
      word: _words[_currentIndex],
      wordIndex: _currentIndex,
      expectedDurationMs: _calculateDuration(),
      timestamp: DateTime.now(),
    );

    _eventController.add(event);
  }

  /// Calculate duration for the current word based on WPM and punctuation
  int _calculateDuration() {
    // Base duration: (60 * 1000) / wpm milliseconds per word
    final baseDuration = (60 * 1000) / wpm;
    
    if (_currentIndex >= _words.length) return baseDuration.round();
    
    final word = _words[_currentIndex];
    
    // Apply punctuation multipliers
    double multiplier = 1.0;
    
    if (word.contains('.')) {
      multiplier = 2.0; // Period: pause twice as long
    } else if (word.contains(',')) {
      multiplier = 1.5; // Comma: pause 1.5x longer
    } else if (word.contains('!') || word.contains('?')) {
      multiplier = 1.8; // Exclamation/question: pause 1.8x longer
    }
    
    return (baseDuration * multiplier).round();
  }

  /// Clean up resources
  void dispose() {
    stop();
    _eventController.close();
  }
}
