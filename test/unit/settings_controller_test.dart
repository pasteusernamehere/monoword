import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monoword/core/models/pause_config.dart';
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
    expect(loaded.toStored(), defaults.toStored());
  });

  test('every setting is stored under its own key', () async {
    const changed = UserSettings(
      defaultWpm: 450,
      fontSize: 31,
      fontFamily: 'Serif',
      pauses: PauseConfig(
        comma: 1.1,
        period: 1.2,
        questionMark: 1.3,
        exclamation: 1.4,
        semicolon: 1.6,
        colon: 1.7,
        paragraph: 1.8,
      ),
      autoResumeEnabled: false,
      screenOrientation: 'Portrait',
      keepScreenAwake: false,
      themeMode: 'Nord',
    );
    final container = ProviderContainer(
      overrides: [databaseProvider.overrideWithValue(db)],
    );
    addTearDown(container.dispose);
    final controller = container.read(settingsControllerProvider.notifier);
    await pumpEventQueue();

    await controller.update(changed);
    expect(await db.getSettings(), changed.toStored());
    expect((await load()).toStored(), changed.toStored());

    await controller.resetToDefaults();
    expect((await load()).toStored(), const UserSettings().toStored());
  });

  test('stored values survive a restart; unreadable ones use the default',
      () async {
    await db.saveSettings({
      'autoResumeEnabled': 'false',
      'fontSize': '31.0',
      'defaultWpm': 'fast',
    });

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

      final app = TestApp(tester);
      await app.run(
        () => app.db.saveSettings({'screenOrientation': 'Landscape'}),
      );
      await app.launch();
      expect(requests.last, [
        'DeviceOrientation.landscapeLeft',
        'DeviceOrientation.landscapeRight',
      ]);

      Future<void> choose(String orientation) async {
        app.container
            .read(settingsControllerProvider.notifier)
            .update(app.settings.copyWith(screenOrientation: orientation));
        await app.settle();
      }

      await choose('Portrait');
      expect(requests.last, [
        'DeviceOrientation.portraitUp',
        'DeviceOrientation.portraitDown',
      ]);

      await choose('System');
      expect(requests.last, hasLength(4));
    });
  });
}
