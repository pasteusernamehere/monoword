import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:rsvp_reader/core/platform/implementations/ios_lifecycle.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('IosLifecycle', () {
    test('can be created with callbacks', () {
      bool saveCalled = false;
      bool resumeCalled = false;

      final lifecycle = IosLifecycle(
        onSaveProgress: () async => saveCalled = true,
        onResume: () => resumeCalled = true,
      );

      expect(lifecycle, isNotNull);
    });

    test('can register and unregister', () {
      final lifecycle = IosLifecycle(
        onSaveProgress: () async {},
        onResume: () {},
      );

      // Should not throw
      lifecycle.register();
      lifecycle.unregister();
    });

    test('tracks reading state', () {
      bool saveCalled = false;

      final lifecycle = IosLifecycle(
        onSaveProgress: () async => saveCalled = true,
        onResume: () {},
        autoSaveWordThreshold: 5,
      );

      lifecycle.startReading();
      
      // Present words below threshold
      for (int i = 0; i < 4; i++) {
        lifecycle.wordPresented();
      }
      
      // Should not have saved yet
      expect(saveCalled, isFalse);
      
      // One more word should trigger save
      lifecycle.wordPresented();
      expect(saveCalled, isTrue);
    });

    test('handles paused state', () async {
      bool saveCalled = false;

      final lifecycle = IosLifecycle(
        onSaveProgress: () async => saveCalled = true,
        onResume: () {},
      );

      lifecycle.startReading();
      lifecycle.didChangeAppLifecycleState(AppLifecycleState.paused);
      
      // Give async operation time to complete
      await Future.delayed(const Duration(milliseconds: 10));
      
      expect(saveCalled, isTrue);
    });

    test('handles resumed state', () {
      bool resumeCalled = false;

      final lifecycle = IosLifecycle(
        onSaveProgress: () async {},
        onResume: () => resumeCalled = true,
      );

      lifecycle.didChangeAppLifecycleState(AppLifecycleState.resumed);
      
      expect(resumeCalled, isTrue);
    });

    test('handles detached state', () async {
      bool saveCalled = false;

      final lifecycle = IosLifecycle(
        onSaveProgress: () async => saveCalled = true,
        onResume: () {},
      );

      lifecycle.didChangeAppLifecycleState(AppLifecycleState.detached);
      
      // Give async operation time to complete
      await Future.delayed(const Duration(milliseconds: 10));
      
      expect(saveCalled, isTrue);
    });

    test('saves on inactive state when reading', () async {
      bool saveCalled = false;

      final lifecycle = IosLifecycle(
        onSaveProgress: () async => saveCalled = true,
        onResume: () {},
      );

      lifecycle.startReading();
      lifecycle.didChangeAppLifecycleState(AppLifecycleState.inactive);
      
      // Give async operation time to complete
      await Future.delayed(const Duration(milliseconds: 10));
      
      expect(saveCalled, isTrue);
    });

    test('does not save on inactive state when not reading', () async {
      bool saveCalled = false;

      final lifecycle = IosLifecycle(
        onSaveProgress: () async => saveCalled = true,
        onResume: () {},
      );

      // Not reading
      lifecycle.didChangeAppLifecycleState(AppLifecycleState.inactive);
      
      // Give async operation time to complete
      await Future.delayed(const Duration(milliseconds: 10));
      
      expect(saveCalled, isFalse);
    });

    test('can dispose safely', () {
      final lifecycle = IosLifecycle(
        onSaveProgress: () async {},
        onResume: () {},
      );

      lifecycle.register();
      lifecycle.dispose();
      
      // Should not throw when disposing again
      lifecycle.dispose();
    });
  });

  group('IosAutoSaveConfig', () {
    test('has sensible defaults', () {
      const config = IosAutoSaveConfig.defaultConfig;
      
      expect(config.timeInterval, const Duration(seconds: 30));
      expect(config.wordThreshold, equals(50));
      expect(config.saveOnBackground, isTrue);
      expect(config.saveOnInactive, isTrue);
    });

    test('can be customized', () {
      const config = IosAutoSaveConfig(
        timeInterval: Duration(seconds: 60),
        wordThreshold: 100,
        saveOnBackground: false,
        saveOnInactive: false,
      );
      
      expect(config.timeInterval, const Duration(seconds: 60));
      expect(config.wordThreshold, equals(100));
      expect(config.saveOnBackground, isFalse);
      expect(config.saveOnInactive, isFalse);
    });
  });
}
