/// Abstract interface for controlling screen awake behavior.
/// 
/// Used to prevent the screen from sleeping during reading sessions.
/// Platform-specific implementations will use native wakelock APIs:
/// - Android: WakeLock or FLAG_KEEP_SCREEN_ON
/// - iOS: idleTimerDisabled
abstract class ScreenAwakeService {
  /// Prevent the screen from sleeping.
  Future<void> enable();

  /// Allow the screen to sleep normally.
  Future<void> disable();
}
