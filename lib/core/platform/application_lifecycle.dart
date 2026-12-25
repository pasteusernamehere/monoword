/// Application lifecycle states.
/// 
/// Mirrors Flutter's AppLifecycleState but defined here to keep
/// the interface platform-independent.
enum AppLifecycleState {
  /// The application is in the foreground and interactive
  resumed,
  
  /// The application is not currently interacting with the user
  inactive,
  
  /// The application is not currently visible to the user but is still running
  paused,
  
  /// The application will no longer be interactable
  detached,
}

/// Abstract interface for monitoring application lifecycle events.
/// 
/// Platform-specific implementations will hook into native lifecycle events:
/// - Android: Activity lifecycle callbacks
/// - iOS: UIApplication notifications
abstract class ApplicationLifecycle {
  /// Stream of lifecycle state changes.
  Stream<AppLifecycleState> get stateChanges;

  /// The current lifecycle state.
  AppLifecycleState get currentState;
}
