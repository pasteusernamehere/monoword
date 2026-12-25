import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../core/services/timing_engine.dart';
import '../../../core/services/word_tokenizer.dart';
import 'orp_word_display.dart';
import 'playback_controls.dart';

/// Main RSVP (Rapid Serial Visual Presentation) reader screen.
/// 
/// Displays one word at a time with ORP alignment, controlled by the timing engine.
class RsvpReaderScreen extends StatefulWidget {
  const RsvpReaderScreen({
    super.key,
    required this.sampleWords,
    this.initialWpm = 300,
  });

  /// List of words to display (for testing/demo purposes)
  final List<String> sampleWords;

  /// Initial reading speed in words per minute
  final int initialWpm;

  @override
  State<RsvpReaderScreen> createState() => _RsvpReaderScreenState();
}

class _RsvpReaderScreenState extends State<RsvpReaderScreen> {
  late TimingEngine _timingEngine;
  StreamSubscription<TimingEvent>? _eventSubscription;
  
  List<TokenizedWord> _tokenizedWords = [];
  String _currentWord = '';
  int _currentIndex = 0;
  int _currentWpm = 300;
  bool _isPlaying = false;

  @override
  void initState() {
    super.initState();
    _currentWpm = widget.initialWpm;
    _timingEngine = TimingEngine(wpm: _currentWpm);
    
    // Tokenize the sample words
    final text = widget.sampleWords.join(' ');
    _tokenizedWords = WordTokenizer.tokenize(text);
    
    // Listen to timing engine events
    _eventSubscription = _timingEngine.eventStream.listen((event) {
      if (mounted) {
        setState(() {
          _currentWord = event.word;
          _currentIndex = event.wordIndex;
        });
      }
    });
  }

  @override
  void dispose() {
    _eventSubscription?.cancel();
    _timingEngine.dispose();
    super.dispose();
  }

  void _togglePlayPause() {
    if (_isPlaying) {
      _timingEngine.pause();
      setState(() {
        _isPlaying = false;
      });
    } else {
      if (_currentWord.isEmpty) {
        // Start from beginning
        _timingEngine.startWithTokenizedWords(words: _tokenizedWords);
      } else {
        // Resume from current position
        _timingEngine.resume();
      }
      setState(() {
        _isPlaying = true;
      });
    }
  }

  void _onWpmChanged(double value) {
    final newWpm = value.round();
    setState(() {
      _currentWpm = newWpm;
    });
    _timingEngine.setWpm(newWpm);
  }

  void _nextWord() {
    if (_currentIndex < _tokenizedWords.length - 1) {
      final newIndex = _currentIndex + 1;
      setState(() {
        _currentIndex = newIndex;
        _currentWord = _tokenizedWords[newIndex].text;
      });
      _timingEngine.stop();
      _timingEngine.startWithTokenizedWords(
        words: _tokenizedWords.skip(newIndex).toList(),
      );
      if (_isPlaying) {
        _timingEngine.resume();
      }
    }
  }

  void _previousWord() {
    if (_currentIndex > 0) {
      final newIndex = _currentIndex - 1;
      setState(() {
        _currentIndex = newIndex;
        _currentWord = _tokenizedWords[newIndex].text;
      });
      _timingEngine.stop();
      _timingEngine.startWithTokenizedWords(
        words: _tokenizedWords.skip(newIndex).toList(),
      );
      if (_isPlaying) {
        _timingEngine.resume();
      }
    }
  }

  void _restart() {
    setState(() {
      _currentIndex = 0;
      _currentWord = '';
    });
    _timingEngine.stop();
    _timingEngine.startWithTokenizedWords(words: _tokenizedWords);
    if (!_isPlaying) {
      _timingEngine.pause();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('RSVP Reader'),
        centerTitle: true,
      ),
      body: Column(
        children: [
          // Word display area (takes most of the screen)
          Expanded(
            child: Container(
              color: Theme.of(context).colorScheme.surface,
              child: Center(
                child: _currentWord.isEmpty
                    ? Text(
                        'Tap play to start reading',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              color: Theme.of(context).colorScheme.onSurfaceVariant,
                            ),
                      )
                    : OrpWordDisplay(
                        word: _currentWord,
                        fontSize: 48.0,
                        showOrpHighlight: true,
                      ),
              ),
            ),
          ),
          
          // Playback controls at the bottom
          PlaybackControls(
            isPlaying: _isPlaying,
            onPlayPause: _togglePlayPause,
            wpm: _currentWpm,
            onWpmChanged: _onWpmChanged,
            onNextWord: _nextWord,
            onPreviousWord: _previousWord,
            onRestart: _restart,
          ),
        ],
      ),
    );
  }
}
