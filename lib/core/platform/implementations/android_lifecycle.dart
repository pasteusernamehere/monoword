import 'dart:async';

import 'package:flutter/widgets.dart';

/// Android-specific lifecycle handling using WidgetsBindingObserver.
/// 
/// Listens to app lifecycle events and provides callbacks for:
/// - App going to background (paused)
/// - App returning to foreground (resumed)
/// - App being detached from screen
class AndroidLifecycle with WidgetsBindingObserver {
  AndroidLifecycle({
    required this.onPause,
    required this.onResume,
    required this.onDetach,
  });

  final VoidCallback onPause;
  final VoidCallback onResume;
  final VoidCallback onDetach;

  bool _isRegistered = false;

  /// Register the lifecycle observer.
  void register() {
    if (!_isRegistered) {
      WidgetsBinding.instance.addObserver(this);
      _isRegistered = true;
    }
  }

  /// Unregister the lifecycle observer.
  void unregister() {
    if (_isRegistered) {
      WidgetsBinding.instance.removeObserver(this);
      _isRegistered = false;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);

    switch (state) {
      case AppLifecycleState.paused:
        // App is going to background or being killed
        onPause();
        break;
      
      case AppLifecycleState.resumed:
        // App is returning to foreground
        onResume();
        break;
      
      case AppLifecycleState.detached:
        // App is being detached from the screen (final warning before termination)
        onDetach();
        break;
      
      case AppLifecycleState.inactive:
        // App is in transition (e.g., receiving a call)
        // No action needed for now
        break;
      
      case AppLifecycleState.hidden:
        // App is hidden but not paused (e.g., split-screen mode)
        // No action needed for now
        break;
    }
  }
}

/// Manager for handling lifecycle events in the reader.
/// 
/// Coordinates between lifecycle events and reading state management.
class ReaderLifecycleManager {
  ReaderLifecycleManager({
    required this.onBackground,
    required this.onForeground,
  });

  final Future<void> Function() onBackground;
  final Future<void> Function() onForeground;

  AndroidLifecycle? _lifecycle;
  bool _isInitialized = false;

  /// Initialize lifecycle handling.
  void initialize() {
    if (_isInitialized) return;

    _lifecycle = AndroidLifecycle(
      onPause: () async {
        await onBackground();
      },
      onResume: () async {
        await onForeground();
      },
      onDetach: () async {
        // Final save before process termination
        await onBackground();
      },
    );

    _lifecycle!.register();
    _isInitialized = true;
  }

  /// Cleanup lifecycle handling.
  void dispose() {
    _lifecycle?.unregister();
    _lifecycle = null;
    _isInitialized = false;
  }
}
