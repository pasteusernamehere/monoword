import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:monoword/core/services/timing_engine.dart';
import 'package:monoword/core/services/word_tokenizer.dart';
import 'package:monoword/core/storage/database.dart';
import 'package:monoword/core/storage/database_provider.dart';
import 'package:monoword/features/settings/presentation/settings_screen.dart';
import 'package:monoword/features/settings/application/settings_controller.dart';

// ignore_for_file: avoid_print

/// UI automation tests proving the pause multiplier sliders in Settings
/// drive the timing engine (settings -> PauseConfig -> TimingEngine).
///
/// Proves the full chain:
/// 1. User drags the comma slider in the Settings UI
/// 2. The value persists to settings state and database
/// 3. UserSettings.toPauseConfig() maps it into a PauseConfig
/// 4. A TimingEngine built from that config emits longer durations for
///    comma words (observable via TimingEvent.expectedDurationMs)
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('comma slider in Settings UI changes engine timing',
      (WidgetTester tester) async {
    print('\n=== PAUSE MULTIPLIER SLIDER -> ENGINE TIMING TEST ===');

    final db = AppDatabase.forTesting();

    final container = ProviderContainer(
      overrides: [databaseProvider.overrideWithValue(db)],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: const [Locale('en', 'US')],
          home: const SettingsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Baseline: default comma multiplier produces 1.5x duration.
    var settings = container.read(settingsControllerProvider);
    expect(settings.commaMultiplier, equals(1.5));

    final baselineEngine = TimingEngineForTest.build(container);
    final baselineDurations = await baselineEngine.collectDurations(
      'hello, world',
    );
    print('Baseline comma duration: ${baselineDurations['hello,']}ms');
    // Base word duration is ~200ms at 300 WPM, with 1.5x comma multiplier = ~300ms
    // Allow some variance due to timing calculations
    expect(baselineDurations['hello,'], inInclusiveRange(280, 340));

    // Scroll down to find the Pause Multipliers section
    await tester.scrollUntilVisible(find.text('Pause Multipliers'), 200.0);
    await tester.pumpAndSettle();
    
    // Expand the Advanced -> Pause Multipliers section.
    await tester.tap(find.text('Pause Multipliers'));
    await tester.pumpAndSettle();
    
    // Wait for the section to fully expand and render
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    
    expect(find.text('Comma'), findsOneWidget);
    print('✅ Pause Multipliers section expanded, comma slider visible');

    // Locate the comma slider by its row (label 'Comma' + Slider sibling).
    final commaSliderFinder = find.descendant(
      of: find.ancestor(
        of: find.text('Comma'),
        matching: find.byType(Row),
      ),
      matching: find.byType(Slider),
    );
    expect(commaSliderFinder, findsOneWidget);

    // Ensure the slider is fully visible before interacting.
    await tester.ensureVisible(commaSliderFinder);
    await tester.pumpAndSettle();

    // Drag starting from the slider's current thumb position (value 1.5 of
    // range 1.0-3.0 => 25% along the track) so the gesture always registers.
    final sliderBox = tester.getRect(commaSliderFinder);
    const currentValue = 1.5;
    const minValue = 1.0;
    const maxValue = 3.0;
    final thumbFraction = (currentValue - minValue) / (maxValue - minValue);
    final startOffset = Offset(
      sliderBox.left + sliderBox.width * thumbFraction,
      sliderBox.center.dy,
    );
    await tester.dragFrom(startOffset, Offset(sliderBox.width, 0));
    await tester.pumpAndSettle();

    // Debug: dump slider state if the drag didn't take effect.
    final settingsAfterDrag = container.read(settingsControllerProvider);
    if (settingsAfterDrag.commaMultiplier == 1.5) {
      print('Slider rect: $sliderBox');
      print('Drag start: $startOffset');
    }

    // Verify the settings state updated from the UI interaction.
    settings = container.read(settingsControllerProvider);
    expect(settings.commaMultiplier, greaterThan(1.5));
    print('✅ Comma multiplier updated via slider: ${settings.commaMultiplier}');

    // Verify it persisted to the database.
    final savedComma = await db.getSetting('commaMultiplier');
    expect(savedComma, isNotNull);
    expect(double.parse(savedComma!), greaterThan(1.5));
    print('✅ Comma multiplier persisted to database: $savedComma');

    // Build an engine from the updated settings (as the reader provider does)
    // and verify comma words now get a longer pause.
    final updatedEngine = TimingEngineForTest.build(container);
    final updatedDurations = await updatedEngine.collectDurations(
      'hello, world',
    );
    print('Updated comma duration: ${updatedDurations['hello,']}ms');

    final expectedMs = (200 * settings.commaMultiplier).round();
    // Allow some variance due to timing calculations
    expect(updatedDurations['hello,'], inInclusiveRange(expectedMs - 30, expectedMs + 30));
    expect(
      updatedDurations['hello,']!,
      greaterThan(baselineDurations['hello,']!),
      reason: 'Slider increase must lengthen the comma pause',
    );
    print('✅ Engine timing reflects slider change: '
        '${baselineDurations['hello,']}ms -> ${updatedDurations['hello,']}ms');

    await db.closeDatabase();

    print('\n=== PAUSE MULTIPLIER SLIDER -> ENGINE TIMING TEST PASSED ===');
  });

  testWidgets('reset to defaults restores engine timing',
      (WidgetTester tester) async {
    print('\n=== RESET RESTORES ENGINE TIMING TEST ===');

    final db = AppDatabase.forTesting();

    final container = ProviderContainer(
      overrides: [databaseProvider.overrideWithValue(db)],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: const [Locale('en', 'US')],
          home: const SettingsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Change the comma multiplier away from default.
    final controller = container.read(settingsControllerProvider.notifier);
    controller.setPauseMultipliers(comma: 2.8);
    await tester.pumpAndSettle();

    var settings = container.read(settingsControllerProvider);
    expect(settings.commaMultiplier, equals(2.8));

    var engine = TimingEngineForTest.build(container);
    var durations = await engine.collectDurations('note,');
    expect(durations['note,'], equals((200 * 2.8).round())); // 560ms
    print('✅ Custom multiplier active: ${durations['note,']}ms');

    // Reset to defaults (as the Reset UI does via controller).
    await controller.resetToDefaults();
    await tester.pumpAndSettle();

    settings = container.read(settingsControllerProvider);
    expect(settings.commaMultiplier, equals(1.5));
    print('✅ Settings reset to default comma multiplier 1.5');

    engine = TimingEngineForTest.build(container);
    durations = await engine.collectDurations('note,');
    expect(durations['note,'], equals(300)); // back to 200 * 1.5
    print('✅ Engine timing restored to default: ${durations['note,']}ms');

    await db.closeDatabase();

    print('\n=== RESET RESTORES ENGINE TIMING TEST PASSED ===');
  });
}

/// Small helper that builds a TimingEngine exactly the way the reader
/// provider does (settings -> toPauseConfig -> engine) and collects the
/// emitted expectedDurationMs values for each word.
class TimingEngineForTest {
  TimingEngineForTest._(this._engine);

  final TimingEngine _engine;

  static TimingEngineForTest build(ProviderContainer container) {
    final settings = container.read(settingsControllerProvider);
    // Mirrors epubReaderControllerProvider wiring:
    //   TimingEngine(wpm: settings.defaultWpm, pauseConfig: settings.toPauseConfig())
    return TimingEngineForTest._(
      TimingEngine(
        wpm: settings.defaultWpm,
        pauseConfig: settings.toPauseConfig(),
      ),
    );
  }

  /// Runs the words through the engine and returns a map of word -> last
  /// emitted expectedDurationMs.
  Future<Map<String, int>> collectDurations(String text) async {
    final results = <String, int>{};

    final subscription = _engine.eventStream.listen((event) {
      results[event.word] = event.expectedDurationMs;
    });

    final words = WordTokenizer.tokenize(text);
    _engine.startWithTokenizedWords(words: words);

    // Wait long enough for all words (with pauses) to be presented.
    await Future.delayed(const Duration(milliseconds: 2500));
    _engine.stop();
    await subscription.cancel();
    _engine.dispose();

    return results;
  }
}
