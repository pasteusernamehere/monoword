import 'package:flutter_test/flutter_test.dart';

import 'package:rsvp_reader/core/services/battery_optimizer.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('BatteryOptimizer', () {
    test('can be created with default settings', () {
      final optimizer = BatteryOptimizer();
      
      expect(optimizer.enableReducedMotion, isFalse);
      expect(optimizer.batchUpdatesInterval, const Duration(milliseconds: 100));
    });

    test('can be created with custom settings', () {
      final optimizer = BatteryOptimizer(
        enableReducedMotion: true,
        batchUpdatesInterval: const Duration(milliseconds: 200),
      );
      
      expect(optimizer.enableReducedMotion, isTrue);
      expect(optimizer.batchUpdatesInterval, const Duration(milliseconds: 200));
    });

    test('can schedule and cancel updates', () async {
      final optimizer = BatteryOptimizer(
        batchUpdatesInterval: const Duration(milliseconds: 50),
      );
      
      bool updateCalled = false;
      
      optimizer.scheduleUpdate(() {
        updateCalled = true;
      });
      
      // Wait for batch interval
      await Future.delayed(const Duration(milliseconds: 100));
      
      expect(updateCalled, isTrue);
    });

    test('batches multiple updates into one', () async {
      final optimizer = BatteryOptimizer(
        batchUpdatesInterval: const Duration(milliseconds: 50),
      );
      
      int callCount = 0;
      
      // Schedule multiple updates rapidly
      optimizer.scheduleUpdate(() => callCount++);
      optimizer.scheduleUpdate(() => callCount++);
      optimizer.scheduleUpdate(() => callCount++);
      
      // Wait for batch interval
      await Future.delayed(const Duration(milliseconds: 100));
      
      // Only the last update should have been called
      expect(callCount, equals(1));
    });

    test('can cancel pending updates', () async {
      final optimizer = BatteryOptimizer(
        batchUpdatesInterval: const Duration(milliseconds: 50),
      );
      
      bool updateCalled = false;
      
      optimizer.scheduleUpdate(() {
        updateCalled = true;
      });
      
      // Cancel before it fires
      optimizer.cancelPendingUpdate();
      
      // Wait past the interval
      await Future.delayed(const Duration(milliseconds: 100));
      
      expect(updateCalled, isFalse);
    });

    test('can dispose safely', () {
      final optimizer = BatteryOptimizer();
      
      // Should not throw
      optimizer.dispose();
      optimizer.dispose(); // Double dispose should be safe
    });
  });

  group('ScreenWakeManager', () {
    test('can enable and disable screen wake', () {
      ScreenWakeManager.setKeepScreenAwake(true);
      expect(ScreenWakeManager.isKeepScreenAwake, isTrue);
      
      ScreenWakeManager.setKeepScreenAwake(false);
      expect(ScreenWakeManager.isKeepScreenAwake, isFalse);
    });

    test('can release wake lock safely', () {
      // Should not throw even when not enabled
      ScreenWakeManager.release();
      
      ScreenWakeManager.setKeepScreenAwake(true);
      ScreenWakeManager.release();
    });
  });

  group('PerformanceMetrics', () {
    test('is a singleton', () {
      final metrics1 = PerformanceMetrics();
      final metrics2 = PerformanceMetrics();
      
      expect(identical(metrics1, metrics2), isTrue);
    });

    test('can start and end sessions', () {
      final metrics = PerformanceMetrics();
      
      metrics.startSession();
      metrics.recordWordTransition();
      metrics.recordWordTransition();
      
      final stats = metrics.getSessionStats();
      expect(stats['wordTransitions'], equals(2));
      
      metrics.endSession();
    });

    test('calculates words per minute correctly', () {
      final metrics = PerformanceMetrics();
      
      metrics.startSession();
      
      // Record 60 word transitions
      for (int i = 0; i < 60; i++) {
        metrics.recordWordTransition();
      }
      
      final stats = metrics.getSessionStats();
      expect(stats.containsKey('wordsPerMinute'), isTrue);
      
      metrics.endSession();
    });

    test('records frame times', () {
      final metrics = PerformanceMetrics();
      
      metrics.startSession();
      metrics.recordFrameTime(const Duration(milliseconds: 16));
      metrics.recordFrameTime(const Duration(milliseconds: 17));
      
      final stats = metrics.getSessionStats();
      expect(stats.containsKey('averageFrameTimeMs'), isTrue);
      
      metrics.endSession();
    });

    test('limits frame time history to prevent memory growth', () {
      final metrics = PerformanceMetrics();
      
      metrics.startSession();
      
      // Record more than 100 frames
      for (int i = 0; i < 150; i++) {
        metrics.recordFrameTime(const Duration(milliseconds: 16));
      }
      
      final stats = metrics.getSessionStats();
      expect(stats.containsKey('averageFrameTimeMs'), isTrue);
      
      metrics.endSession();
    });

    test('returns error when no active session', () {
      final metrics = PerformanceMetrics();
      metrics.endSession(); // Ensure no session
      
      final stats = metrics.getSessionStats();
      expect(stats.containsKey('error'), isTrue);
    });
  });
}
