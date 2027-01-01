import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/epub_builder.dart';
import '../helpers/test_app.dart';

void main() {
  /// Presses play and lets a few words pass.
  Future<void> play(TestApp app, WidgetTester tester) async {
    final start = app.reader.currentWordIndex;
    await tester.tap(find.byTooltip('Play'));
    await app.pumpUntil(() => app.reader.currentWordIndex >= start + 2);
    expect(app.reader.isReading, isTrue);
  }

  Future<void> pause(TestApp app, WidgetTester tester) async {
    await tester.tapAt(tester.getCenter(find.byType(Scaffold)));
    await app.settle();
    expect(app.reader.isReading, isFalse);
  }

  Future<void> background(TestApp app) async {
    const [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ].forEach(app.tester.binding.handleAppLifecycleStateChanged);
    await app.wait(const Duration(milliseconds: 100));
  }

  Future<void> foreground(TestApp app) async {
    const [
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ].forEach(app.tester.binding.handleAppLifecycleStateChanged);
    await app.tester.pump();
  }

  group('playback', () {
    testWidgets('shows one word at a time; a tap pauses', (tester) async {
      final app = TestApp(tester);
      await app.openReader();
      expect(find.text('c1w0'), findsOneWidget);
      expect(app.wakelock.isOn, isFalse);

      await play(app, tester);
      expect(find.text('c1w${app.reader.currentWordIndex}'), findsOneWidget);
      for (final control in ['Play', 'Back', 'Settings', 'Add Bookmark']) {
        expect(find.byTooltip(control), findsNothing);
      }
      expect(app.wakelock.isOn, isTrue);

      await pause(app, tester);
      expect(find.byTooltip('Play'), findsOneWidget);
      expect(app.wakelock.isOn, isFalse);

      // Playing again continues from there.
      final reached = app.reader.currentWordIndex;
      await play(app, tester);
      expect(app.reader.currentWordIndex, greaterThan(reached));
      await pause(app, tester);
    });

    testWidgets('stops at the end of the chapter', (tester) async {
      final app = TestApp(tester);
      final id = await app.openReader(
        chapter: 2,
        word: TestApp.wordsPerChapter - 4,
      );
      await play(app, tester);
      await app.pumpUntil(() => !app.reader.isReading);
      await app.settle();

      expect(app.position, (2, TestApp.wordsPerChapter - 1));
      expect(find.text('Chapter finished'), findsOneWidget);
      expect(find.byTooltip('Play'), findsOneWidget);
      expect(app.wakelock.isOn, isFalse);
      final saved = await app.run(() => app.db.getProgress(id));
      expect(saved!.wordIndex, TestApp.wordsPerChapter - 1);
    });

    testWidgets('leaves the screen alone when told to', (tester) async {
      final app = TestApp(tester);
      await app.run(() => app.db.saveSettings({'keepScreenAwake': 'false'}));
      await app.openReader();
      await play(app, tester);
      expect(app.wakelock.isOn, isFalse);
      await pause(app, tester);
    });

    testWidgets('system back stops it', (tester) async {
      final app = TestApp(tester);
      await app.openReader();
      await play(app, tester);
      await app.systemBack();
      expect(find.text('Library'), findsOneWidget);
      expect(app.reader.isReading, isFalse);
      expect(app.wakelock.isOn, isFalse);
    });
  });

  group('leaving the app', () {
    testWidgets('pauses, and resumes on return', (tester) async {
      final app = TestApp(tester);
      await app.openReader();
      await play(app, tester);

      await background(app);
      expect(app.reader.isReading, isFalse);
      expect(app.wakelock.isOn, isFalse);
      final word = app.reader.currentWordIndex;
      await app.wait(const Duration(seconds: 2));
      expect(app.reader.currentWordIndex, word);

      await foreground(app);
      expect(app.reader.isReading, isTrue);
      expect(app.wakelock.isOn, isTrue);
      await pause(app, tester);
    });

    testWidgets('stays paused when auto-resume is off', (tester) async {
      final app = TestApp(tester);
      await app.run(() => app.db.saveSettings({'autoResumeEnabled': 'false'}));
      await app.openReader();
      await play(app, tester);
      await background(app);
      await foreground(app);
      expect(app.reader.isReading, isFalse);
      await app.settle();
    });

    testWidgets('stays paused when it was paused by hand', (tester) async {
      final app = TestApp(tester);
      await app.openReader();
      await background(app);
      await foreground(app);
      expect(app.reader.isReading, isFalse);
      await app.settle();
    });
  });

  group('position', () {
    testWidgets('moves back and forward by sentence', (tester) async {
      final app = TestApp(tester);
      await app.addBook(
        epub: buildEpub(
          chapters: {'A': '<p>One two. Three four five. Six seven.</p>'},
        ),
        chapter: 0,
        word: 3,
      );
      await app.launch();
      await app.tap(find.text('Numbered Book'));
      expect(find.text('four'), findsOneWidget);

      await app.tap(find.byTooltip('Next sentence'));
      expect(find.text('Six'), findsOneWidget);
      await app.tap(find.byTooltip('Previous sentence'));
      expect(find.text('Three'), findsOneWidget);
      await app.tap(find.byTooltip('Previous sentence'));
      expect(find.text('One'), findsOneWidget);
    });

    testWidgets('is restored after leaving and after a restart',
        (tester) async {
      final app = TestApp(tester);
      await app.openReader(word: 10);
      await play(app, tester);
      await pause(app, tester);
      final position = app.position;
      expect(position.$2, greaterThan(10));

      await app.tap(find.byTooltip('Back'));
      await app.tap(find.text('Numbered Book'));
      expect(app.position, position);

      await app.launch();
      await app.tap(find.text('Numbered Book'));
      expect(app.position, position);
      expect(find.text('c1w${position.$2}'), findsOneWidget);
    });
  });

  group('cover page', () {
    testWidgets('greets the first open only', (tester) async {
      final app = TestApp(tester);
      await app.addBook(cover: pixelPng);
      await app.launch();
      await app.tap(find.text('Numbered Book'));
      expect(find.text('Start Reading'), findsOneWidget);

      await app.tap(find.byTooltip('Back to Library'));
      expect(find.text('Library'), findsOneWidget);

      await app.tap(find.text('Numbered Book'));
      await app.tap(find.text('Start Reading'));
      expect(find.text('c0w0'), findsOneWidget);
      await app.tap(find.byTooltip('Next chapter'));
      await app.tap(find.byTooltip('Back'));

      await app.tap(find.text('Numbered Book'));
      expect(find.text('Start Reading'), findsNothing);
      expect(find.text('c1w0'), findsOneWidget);
    });
  });

  group('a book that cannot be opened', () {
    Future<void> expectError(TestApp app, String reason) async {
      expect(find.text('Could not open this book'), findsOneWidget);
      expect(find.textContaining(reason), findsOneWidget);
      await app.tap(find.text('Back to Library'));
      expect(find.text('Library'), findsOneWidget);
    }

    testWidgets('because its file is gone', (tester) async {
      final app = TestApp(tester);
      await app.addBook();
      app.storage.files.clear();
      await app.launch();
      await app.tap(find.text('Numbered Book'));
      await expectError(app, 'The file of this book is missing.');
    });

    testWidgets('because it is no longer in the library', (tester) async {
      final app = TestApp(tester);
      final id = await app.addBook();
      await app.launch();
      await app.run(() => app.db.deleteBook(id));
      await app.tap(find.text('Numbered Book'));
      await expectError(app, 'not in the library');
    });

    testWidgets('because its file is damaged', (tester) async {
      final app = TestApp(tester);
      await app.addBook(epub: Uint8List(8));
      await app.launch();
      await app.tap(find.text('Numbered Book'));
      await expectError(app, 'could not be read');
    });
  });

  testWidgets('a slow book left with Back does not replace the next one',
      (tester) async {
    final app = TestApp(tester);
    await app.addBook(title: 'Slow Book');
    final id = await app.addBook(title: 'Quick Book');
    final arrival = Completer<void>();
    app.storage.delays['Slow Book.epub'] = arrival.future;
    await app.launch();

    await tester.tap(find.text('Slow Book'));
    await app.pumpUntil(
      () => find.byType(CircularProgressIndicator).evaluate().isNotEmpty,
    );
    await app.systemBack();
    await app.tap(find.text('Quick Book'));
    expect(app.reader.databaseBookId, id);

    arrival.complete();
    await app.settle();
    expect(app.reader.databaseBookId, id);
  });

  testWidgets('a chapter without words can be opened and left', (tester) async {
    final app = TestApp(tester);
    await app.addBook(
      epub: buildEpub(
        chapters: {
          'Intro': '<p>intro</p>',
          'Plate': '<img src="a.png"/>',
          'Text': '<p>word</p>',
        },
      ),
    );
    await app.launch();
    await app.tap(find.text('Numbered Book'));
    await app.tap(find.byTooltip('Next chapter'));
    for (final control in ['Play', 'Next sentence', 'Previous sentence']) {
      await app.tap(find.byTooltip(control));
    }
    expect(app.reader.isReading, isFalse);
    expect(find.text('This chapter has no text'), findsOneWidget);
    await app.tap(find.byTooltip('Next chapter'));
    expect(find.text('word'), findsOneWidget);
  });

  testWidgets('a long word shrinks to fit the screen', (tester) async {
    const word = 'Donaudampfschifffahrtsgesellschaftskapitän';
    final app = TestApp(tester);
    await app.run(() => app.db.saveSettings({'fontSize': '48.0'}));
    await app.addBook(epub: buildEpub(chapters: {'A': '<p>$word</p>'}));
    await app.launch();
    await app.tap(find.text('Numbered Book'));

    final rect = tester.getRect(find.text(word));
    final screen = tester.getRect(find.byType(Scaffold));
    expect(rect.left, greaterThanOrEqualTo(screen.left));
    expect(rect.right, lessThanOrEqualTo(screen.right));
  });

  group('languages', () {
    Future<void> openBook(TestApp app, String text, String language) async {
      await app.addBook(
        epub: buildEpub(language: language, chapters: {'A': '<p>$text</p>'}),
      );
      await app.launch();
      await app.tap(find.text('Numbered Book'));
    }

    testWidgets('Chinese is shown word by word', (tester) async {
      final app = TestApp(tester);
      await openBook(app, '我今天很高兴。', 'zh');
      expect(app.reader.tokenizedWords.length, greaterThan(2));
      expect(find.text('我今天很高兴。'), findsNothing);
      await play(app, tester);
      await app.pumpUntil(() => !app.reader.isReading);
      await app.settle();
    });

    testWidgets('the progress bars of an Arabic book fill from the right',
        (tester) async {
      final app = TestApp(tester);
      await openBook(app, 'مرحبا بالعالم', 'ar');
      final bars = find.byType(LinearProgressIndicator);
      expect(bars, findsNWidgets(2));
      for (final bar in bars.evaluate()) {
        expect(Directionality.of(bar), TextDirection.rtl);
      }
    });

    testWidgets('Arabic words run right to left', (tester) async {
      final app = TestApp(tester);
      await openBook(app, 'مرحبا، كيف حالك؟', 'ar');
      expect(
        tester.widget<Text>(find.text('مرحبا،')).textDirection,
        TextDirection.rtl,
      );
    });
  });
}
