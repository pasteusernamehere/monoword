import 'dart:async';

import 'package:flutter/widgets.dart';

/// iOS-specific lifecycle handling with aggressive state preservation.
/// 
/// iOS is more aggressive about terminating backgrounded apps than Android.
/// This implementation ensures state is saved frequently, not just on lifecycle events,
/// because the app may be suspended or terminated without warning.
class IosLifecycle with WidgetsBindingObserver {
  IosLifecycle({
    required this.onSaveProgress,
    required this.onResume,
    this.autoSaveInterval = const Duration(seconds: 30),
    this.autoSaveWordThreshold = 50,
  });

  final Future<void> Function() onSaveProgress;
  final VoidCallback onResume;
  
  /// Auto-save interval in seconds (default: 30 seconds)
  final Duration autoSaveInterval;
  
  /// Auto-save after this many words (default: 50 words)
  final int autoSaveWordThreshold;

  Timer? _autoSaveTimer;
  int _wordsSinceLastSave = 0;
  bool _isRegistered = false;
  bool _isReading = false;

  /// Register the lifecycle observer and start auto-save timer.
  void register() {
    if (!_isRegistered) {
      WidgetsBinding.instance.addObserver(this);
      _isRegistered = true;
      _startAutoSaveTimer();
    }
  }

  /// Unregister the lifecycle observer and stop auto-save timer.
  void unregister() {
    if (_isRegistered) {
      WidgetsBinding.instance.removeObserver(this);
      _isRegistered = false;
      _stopAutoSaveTimer();
    }
  }

  /// Notify that reading has started.
  void startReading() {
    _isReading = true;
    _wordsSinceLastSave = 0;
  }

  /// Notify that reading has stopped.
  void stopReading() {
    _isReading = false;
  }

  /// Notify that a word has been presented (for word-based auto-save).
  void wordPresented() {
    if (!_isReading) return;
    
    _wordsSinceLastSave++;
    
    // Auto-save after threshold words
    if (_wordsSinceLastSave >= autoSaveWordThreshold) {
      _saveProgress();
      _wordsSinceLastSave = 0;
    }
  }

  /// Start the periodic auto-save timer.
  void _startAutoSaveTimer() {
    _autoSaveTimer?.cancel();
    _autoSaveTimer = Timer.periodic(autoSaveInterval, (timer) {
      if (_isReading) {
        _saveProgress();
      }
    });
  }

  /// Stop the periodic auto-save timer.
  void _stopAutoSaveTimer() {
    _autoSaveTimer?.cancel();
    _autoSaveTimer = null;
  }

  /// Save progress immediately.
  Future<void> _saveProgress() async {
    await onSaveProgress();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);

    switch (state) {
      case AppLifecycleState.paused:
        // App is going to background or being suspended
        // Save immediately - iOS may terminate without warning
        _saveProgress();
        _isReading = false;
        break;
      
      case AppLifecycleState.resumed:
        // App is returning to foreground
        onResume();
        break;
      
      case AppLifecycleState.inactive:
        // App is in transition - save state as precaution
        if (_isReading) {
          _saveProgress();
        }
        break;
      
      case AppLifecycleState.detached:
        // Final warning before termination
        _saveProgress();
        break;
      
      case AppLifecycleState.hidden:
        // App is hidden but not paused (e.g., split-screen on iPad)
        // Save state as precaution
        if (_isReading) {
          _saveProgress();
        }
        break;
    }
  }

  /// Dispose of resources.
  void dispose() {
    unregister();
  }
}

/// Auto-save strategy configuration for iOS.
class IosAutoSaveConfig {
  const IosAutoSaveConfig({
    this.timeInterval = const Duration(seconds: 30),
    this.wordThreshold = 50,
    this.saveOnBackground = true,
    this.saveOnInactive = true,
  });

  /// Time-based auto-save interval
  final Duration timeInterval;
  
  /// Word-count-based auto-save threshold
  final int wordThreshold;
  
  /// Save when app goes to background
  final bool saveOnBackground;
  
  /// Save when app becomes inactive
  final bool saveOnInactive;

  /// Default configuration optimized for iOS
  static const IosAutoSaveConfig defaultConfig = IosAutoSaveConfig();
}
