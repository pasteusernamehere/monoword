import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monoword/core/storage/database.dart';
import 'package:monoword/core/storage/database_provider.dart';
import 'package:monoword/features/settings/application/settings_controller.dart';

import '../helpers/test_app.dart';

void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase.forTesting();
    addTearDown(db.close);
  });

  /// Loads the settings the way a fresh app start does.
  Future<UserSettings> load() async {
    final container = ProviderContainer(
      overrides: [databaseProvider.overrideWithValue(db)],
    );
    addTearDown(container.dispose);
    container.read(settingsControllerProvider);
    await pumpEventQueue();
    return container.read(settingsControllerProvider);
  }

  test('a fresh install loads the documented defaults', () async {
    final loaded = await load();
    const defaults = UserSettings();

    expect(loaded.autoResumeEnabled, isTrue);
    expect(loaded.keepScreenAwake, defaults.keepScreenAwake);
    expect(loaded.defaultWpm, defaults.defaultWpm);
    expect(loaded.fontSize, defaults.fontSize);
    expect(loaded.fontFamily, defaults.fontFamily);
    expect(loaded.themeMode, defaults.themeMode);
    expect(loaded.screenOrientation, defaults.screenOrientation);
    expect(loaded.commaMultiplier, defaults.commaMultiplier);
    expect(loaded.periodMultiplier, defaults.periodMultiplier);
    expect(loaded.questionMarkMultiplier, defaults.questionMarkMultiplier);
    expect(loaded.exclamationMultiplier, defaults.exclamationMultiplier);
    expect(loaded.semicolonMultiplier, defaults.semicolonMultiplier);
    expect(loaded.colonMultiplier, defaults.colonMultiplier);
    expect(loaded.paragraphMultiplier, defaults.paragraphMultiplier);
  });

  test('stored values survive a restart; unreadable ones use the default',
      () async {
    await db.setSetting('autoResumeEnabled', 'false');
    await db.setSetting('fontSize', '31.0');
    await db.setSetting('defaultWpm', 'fast');

    final loaded = await load();
    expect(loaded.autoResumeEnabled, isFalse);
    expect(loaded.fontSize, 31);
    expect(loaded.defaultWpm, 300);
  });

  group('screen orientation', () {
    testWidgets('is applied at startup and when changed', (tester) async {
      final requests = <List<Object?>>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'SystemChrome.setPreferredOrientations') {
            requests.add(call.arguments as List<Object?>);
          }
          return null;
        },
      );

      final app = TestApp();
      await app.db.setSetting('screenOrientation', 'Landscape');
      await app.pump(tester);
      expect(requests.last, [
        'DeviceOrientation.landscapeLeft',
        'DeviceOrientation.landscapeRight',
      ]);

      final container = ProviderScope.containerOf(
        tester.element(find.text('Library')),
      );
      container
          .read(settingsControllerProvider.notifier)
          .setScreenOrientation('Portrait');
      await app.settle(tester);
      expect(requests.last, [
        'DeviceOrientation.portraitUp',
        'DeviceOrientation.portraitDown',
      ]);

      container
          .read(settingsControllerProvider.notifier)
          .setScreenOrientation('System');
      await app.settle(tester);
      expect(requests.last, hasLength(4));
    });
  });
}
