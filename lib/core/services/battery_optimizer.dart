import 'dart:async';

import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

/// Battery and resource optimization utilities for RSVP reading.
/// 
/// This service helps minimize battery consumption during reading sessions
/// by optimizing timing, UI updates, and resource usage.
class BatteryOptimizer {
  BatteryOptimizer({
    this.enableReducedMotion = false,
    this.batchUpdatesInterval = const Duration(milliseconds: 100),
  });

  /// Whether to use reduced motion (fewer animations) to save battery
  final bool enableReducedMotion;
  
  /// Interval for batching UI updates to reduce rebuild frequency
  final Duration batchUpdatesInterval;

  Ticker? _ticker;
  Timer? _batchTimer;
  VoidCallback? _pendingUpdate;

  /// Start an optimized ticker for word transitions.
  /// 
  /// Uses a single Ticker instead of multiple Timers to reduce CPU wake-ups.
  void startTicker(TickerCallback callback) {
    _ticker?.stop();
    _ticker = Ticker((duration) {
      // Throttle updates if reduced motion is enabled
      if (enableReducedMotion) {
        // Only update every other frame to save battery
        if (duration.inMilliseconds.isEven) {
          callback(duration);
        }
      } else {
        callback(duration);
      }
    })..start();
  }

  /// Stop the ticker and release resources.
  void stopTicker() {
    _ticker?.stop();
    _ticker = null;
  }

  /// Schedule a batched UI update to reduce rebuild frequency.
  /// 
  /// Multiple calls within [batchUpdatesInterval] will result in only
  /// one actual update, reducing unnecessary widget rebuilds.
  void scheduleUpdate(VoidCallback update) {
    _pendingUpdate = update;
    
    _batchTimer?.cancel();
    _batchTimer = Timer(batchUpdatesInterval, () {
      _pendingUpdate?.call();
      _pendingUpdate = null;
    });
  }

  /// Cancel any pending batched updates.
  void cancelPendingUpdate() {
    _batchTimer?.cancel();
    _batchTimer = null;
    _pendingUpdate = null;
  }

  /// Dispose of all resources.
  void dispose() {
    stopTicker();
    cancelPendingUpdate();
  }
}

/// Widget that automatically manages battery optimization lifecycle.
/// 
/// Wraps the reading screen to ensure proper cleanup of ticker and timers
/// when the widget is removed from the tree.
class BatteryOptimizedWidget extends StatefulWidget {
  const BatteryOptimizedWidget({
    super.key,
    required this.child,
    required this.optimizer,
  });

  final Widget child;
  final BatteryOptimizer optimizer;

  @override
  State<BatteryOptimizedWidget> createState() => _BatteryOptimizedWidgetState();
}

class _BatteryOptimizedWidgetState extends State<BatteryOptimizedWidget> {
  @override
  void dispose() {
    widget.optimizer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return widget.child;
  }
}

/// Utility for managing screen wake lock based on user preferences.
class ScreenWakeManager {
  static bool _isAwakeEnabled = false;

  /// Enable or disable keeping the screen awake.
  /// 
  /// This should respect the user's preference from settings.
  static void setKeepScreenAwake(bool enabled) {
    _isAwakeEnabled = enabled;
    
    if (enabled) {
      // In a real implementation, this would use a plugin like:
      // - wakelock_plus for Flutter
      // - Android WakeLock API
      // - iOS idleTimerDisabled
      debugPrint('Screen wake lock enabled');
    } else {
      debugPrint('Screen wake lock disabled');
    }
  }

  /// Check if screen wake is currently enabled.
  static bool get isKeepScreenAwake => _isAwakeEnabled;

  /// Release the wake lock (call when app backgrounds).
  static void release() {
    if (_isAwakeEnabled) {
      // In a real implementation, this would release the actual wake lock
      debugPrint('Screen wake lock released');
    }
  }
}

/// Performance metrics collector for monitoring resource usage.
class PerformanceMetrics {
  static final PerformanceMetrics _instance = PerformanceMetrics._internal();
  factory PerformanceMetrics() => _instance;
  PerformanceMetrics._internal();

  int _wordTransitionsCount = 0;
  DateTime? _sessionStart;
  final List<int> _frameTimesMs = [];

  /// Start a new reading session.
  void startSession() {
    _sessionStart = DateTime.now();
    _wordTransitionsCount = 0;
    _frameTimesMs.clear();
  }

  /// Record a word transition.
  void recordWordTransition() {
    _wordTransitionsCount++;
  }

  /// Record a frame time for performance monitoring.
  void recordFrameTime(Duration duration) {
    _frameTimesMs.add(duration.inMilliseconds);
    
    // Keep only last 100 frames to avoid memory growth
    if (_frameTimesMs.length > 100) {
      _frameTimesMs.removeAt(0);
    }
  }

  /// Get current session statistics.
  Map<String, dynamic> getSessionStats() {
    if (_sessionStart == null) {
      return {'error': 'No active session'};
    }

    final duration = DateTime.now().difference(_sessionStart!);
    final wordsPerMinute = _wordTransitionsCount / (duration.inSeconds / 60);
    
    final avgFrameTime = _frameTimesMs.isEmpty 
        ? 0.0 
        : _frameTimesMs.reduce((a, b) => a + b) / _frameTimesMs.length;

    return {
      'duration': duration.inSeconds,
      'wordTransitions': _wordTransitionsCount,
      'wordsPerMinute': wordsPerMinute.toStringAsFixed(1),
      'averageFrameTimeMs': avgFrameTime.toStringAsFixed(2),
      'frameRateFps': avgFrameTime > 0 ? (1000 / avgFrameTime).toStringAsFixed(1) : 'N/A',
    };
  }

  /// End the current session.
  void endSession() {
    _sessionStart = null;
  }
}
