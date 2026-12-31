import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:icu_kit/icu_kit.dart';
import 'package:material_ui/material_ui.dart';
import 'package:monoword/features/reader/application/epub_reader_controller.dart';

import '../helpers/test_app.dart';

void main() {
  setUpAll(IcuKit.init);

  EpubReaderState reader(WidgetTester tester) => ProviderScope.containerOf(
        tester.element(find.byType(MaterialApp)),
      ).read(epubReaderControllerProvider);

  Future<TestApp> open(
    WidgetTester tester, {
    Map<String, String> settings = const {},
  }) async {
    final app = TestApp();
    for (final MapEntry(:key, :value) in settings.entries) {
      await app.db.setSetting(key, value);
    }
    await app.addBook(chapter: 1);
    await app.pump(tester);
    await app.openBook(tester);
    return app;
  }

  Future<void> play(WidgetTester tester) async {
    await tester.tap(find.byTooltip('Play'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
  }

  Future<void> background(WidgetTester tester) async {
    for (final s in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(s);
    }
    await tester.pump();
  }

  Future<void> foreground(WidgetTester tester) async {
    for (final s in [
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(s);
    }
    await tester.pump();
  }

  testWidgets('playing hides the controls and keeps the screen awake',
      (tester) async {
    final app = await open(tester);
    expect(app.wakelock.isOn, isFalse);

    await play(tester);
    expect(reader(tester).isReading, isTrue);
    expect(find.byTooltip('Play'), findsNothing);
    expect(app.wakelock.isOn, isTrue);

    await tester.tapAt(const Offset(400, 300));
    await app.settle(tester);
    expect(reader(tester).isReading, isFalse);
    expect(find.byTooltip('Play'), findsOneWidget);
    expect(app.wakelock.isOn, isFalse, reason: 'tapping to pause');
  });

  testWidgets('finishing the chapter releases the screen', (tester) async {
    final app = await open(tester, settings: {'defaultWpm': '1000'});
    await play(tester);
    for (var i = 0; i < 600 && reader(tester).isReading; i++) {
      await tester.pump(const Duration(milliseconds: 500));
    }
    expect(reader(tester).isReading, isFalse);
    expect(app.wakelock.isOn, isFalse);
    expect(find.byTooltip('Play'), findsOneWidget);
    await app.settle(tester);
  });

  testWidgets('the screen may sleep when the setting is off', (tester) async {
    final app = await open(tester, settings: {'keepScreenAwake': 'false'});
    await play(tester);
    expect(reader(tester).isReading, isTrue);
    expect(app.wakelock.isOn, isFalse);
    await tester.tapAt(const Offset(400, 300));
    await app.settle(tester);
  });

  testWidgets('reading pauses in the background and resumes on return',
      (tester) async {
    final app = await open(tester);
    await play(tester);

    await background(tester);
    expect(reader(tester).isReading, isFalse);
    expect(app.wakelock.isOn, isFalse);
    final word = reader(tester).currentWordIndex;
    await tester.pump(const Duration(seconds: 5));
    expect(reader(tester).currentWordIndex, word);

    await foreground(tester);
    expect(reader(tester).isReading, isTrue);
    expect(app.wakelock.isOn, isTrue);
    await tester.tapAt(const Offset(400, 300));
    await app.settle(tester);
  });

  testWidgets('reading stays paused on return when auto-resume is off',
      (tester) async {
    final app = await open(tester, settings: {'autoResumeEnabled': 'false'});
    await play(tester);
    await background(tester);
    await foreground(tester);
    expect(reader(tester).isReading, isFalse);
    await app.settle(tester);
  });

  testWidgets('a book paused by hand stays paused on return', (tester) async {
    final app = await open(tester);
    await background(tester);
    await foreground(tester);
    expect(reader(tester).isReading, isFalse);
    await app.settle(tester);
  });

  testWidgets('system back while reading stops playback', (tester) async {
    final app = await open(tester);
    await play(tester);
    await tester.binding.handlePopRoute();
    await app.settle(tester);

    expect(find.text('Library'), findsOneWidget);
    expect(reader(tester).isReading, isFalse);
    expect(app.wakelock.isOn, isFalse);
  });

  testWidgets('the font settings apply to the displayed word', (tester) async {
    final app = await open(
      tester,
      settings: {'fontFamily': 'Monospace', 'fontSize': '40.0'},
    );
    final state = reader(tester);
    final word = tester.widget<Text>(
      find.text(state.tokenizedWords[state.currentWordIndex].text).first,
    );
    expect(word.style!.fontFamily, 'monospace');
    expect(word.style!.fontSize, 40);
    await app.settle(tester);
  });
}
