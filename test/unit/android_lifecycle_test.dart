import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:rsvp_reader/core/platform/implementations/android_lifecycle.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('AndroidLifecycle', () {
    test('can be created with callbacks', () {
      // ignore: unused_local_variable
      bool pauseCalled = false;
      // ignore: unused_local_variable
      bool resumeCalled = false;
      // ignore: unused_local_variable
      bool detachCalled = false;

      final lifecycle = AndroidLifecycle(
        onPause: () => pauseCalled = true,
        onResume: () => resumeCalled = true,
        onDetach: () => detachCalled = true,
      );

      expect(lifecycle, isNotNull);
    });

    test('can register and unregister', () {
      final lifecycle = AndroidLifecycle(
        onPause: () {},
        onResume: () {},
        onDetach: () {},
      );

      // Should not throw
      lifecycle.register();
      lifecycle.unregister();
    });

    test('handles paused state', () {
      bool pauseCalled = false;

      final lifecycle = AndroidLifecycle(
        onPause: () => pauseCalled = true,
        onResume: () {},
        onDetach: () {},
      );

      lifecycle.didChangeAppLifecycleState(AppLifecycleState.paused);

      expect(pauseCalled, isTrue);
    });

    test('handles resumed state', () {
      bool resumeCalled = false;

      final lifecycle = AndroidLifecycle(
        onPause: () {},
        onResume: () => resumeCalled = true,
        onDetach: () {},
      );

      lifecycle.didChangeAppLifecycleState(AppLifecycleState.resumed);

      expect(resumeCalled, isTrue);
    });

    test('handles detached state', () {
      bool detachCalled = false;

      final lifecycle = AndroidLifecycle(
        onPause: () {},
        onResume: () {},
        onDetach: () => detachCalled = true,
      );

      lifecycle.didChangeAppLifecycleState(AppLifecycleState.detached);

      expect(detachCalled, isTrue);
    });

    test('ignores inactive state', () {
      bool anyCallbackCalled = false;

      final lifecycle = AndroidLifecycle(
        onPause: () => anyCallbackCalled = true,
        onResume: () => anyCallbackCalled = true,
        onDetach: () => anyCallbackCalled = true,
      );

      lifecycle.didChangeAppLifecycleState(AppLifecycleState.inactive);

      expect(anyCallbackCalled, isFalse);
    });

    test('ignores hidden state', () {
      bool anyCallbackCalled = false;

      final lifecycle = AndroidLifecycle(
        onPause: () => anyCallbackCalled = true,
        onResume: () => anyCallbackCalled = true,
        onDetach: () => anyCallbackCalled = true,
      );

      lifecycle.didChangeAppLifecycleState(AppLifecycleState.hidden);

      expect(anyCallbackCalled, isFalse);
    });
  });

  group('ReaderLifecycleManager', () {
    test('can be created with callbacks', () {
      final manager = ReaderLifecycleManager(
        onBackground: () async {},
        onForeground: () async {},
      );

      expect(manager, isNotNull);
    });

    test('can initialize and dispose', () async {
      // ignore: unused_local_variable
      bool backgroundCalled = false;
      // ignore: unused_local_variable
      bool foregroundCalled = false;

      final manager = ReaderLifecycleManager(
        onBackground: () async {
          backgroundCalled = true;
        },
        onForeground: () async {
          foregroundCalled = true;
        },
      );

      // Should not throw
      manager.initialize();
      manager.dispose();
    });

    test('can be initialized multiple times safely', () {
      final manager = ReaderLifecycleManager(
        onBackground: () async {},
        onForeground: () async {},
      );

      // Multiple initializes should not cause issues
      manager.initialize();
      manager.initialize();
      manager.dispose();
    });
  });
}
