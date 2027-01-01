import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:monoword/features/reader/application/epub_reader_controller.dart';
import 'package:monoword/features/reader/presentation/widgets/reading_status.dart';
import 'package:monoword/features/settings/application/settings_controller.dart';

import '../helpers/epub_builder.dart';
import '../helpers/test_app.dart';

void main() {
  bool enabled(WidgetTester tester, String tooltip) =>
      tester
          .widget<IconButton>(
            find.ancestor(
              of: find.byTooltip(tooltip),
              matching: find.byType(IconButton),
            ),
          )
          .onPressed !=
      null;

  testWidgets('next and previous change the text and save', (tester) async {
    final app = TestApp(tester);
    final id = await app.openReader(chapter: 1, word: 6);
    expect(find.text('Chapter 2'), findsOneWidget);

    await app.tap(find.byTooltip('Next chapter'));
    expect(find.text('c2w0'), findsOneWidget);
    expect(find.text('Chapter 3'), findsOneWidget);
    expect((await app.run(() => app.db.getProgress(id)))!.chapterIndex, 2);

    await app.tap(find.byTooltip('Previous chapter'));
    await app.tap(find.byTooltip('Previous chapter'));
    expect(find.text('c0w0'), findsOneWidget);
    expect((await app.run(() => app.db.getProgress(id)))!.chapterIndex, 0);
  });

  testWidgets('the buttons are disabled at either end of the book',
      (tester) async {
    final app = TestApp(tester);
    await app.openReader(chapter: 0);
    expect(enabled(tester, 'Previous chapter'), isFalse);
    expect(enabled(tester, 'Next chapter'), isTrue);

    await app.tap(find.byTooltip('Back'));
    await app.addBook(title: 'Last', chapter: TestApp.chapterCount - 1);
    await app.launch();
    await app.tap(find.text('Last'));
    expect(enabled(tester, 'Previous chapter'), isTrue);
    expect(enabled(tester, 'Next chapter'), isFalse);
  });

  group('the status while paused', () {
    List<double?> bars(WidgetTester tester) => [
          for (final bar in tester.widgetList<LinearProgressIndicator>(
            find.byType(LinearProgressIndicator),
          ))
            bar.value,
        ];

    testWidgets('shows the place in the chapter and the book', (tester) async {
      final app = TestApp(tester);
      // Word 13 of 39 in the sixth of ten chapters.
      await app.openReader(chapter: 5, word: 13);
      expect(find.text('Chapter 6'), findsOneWidget);
      expect(find.text('6 of 10 in the contents'), findsOneWidget);
      expect(find.text('33%'), findsOneWidget);
      expect(find.text('53%'), findsOneWidget);
      expect(bars(tester), [closeTo(1 / 3, 0.001), closeTo(0.5333, 0.001)]);

      await app.tap(find.byTooltip('Next chapter'));
      expect(find.text('7 of 10 in the contents'), findsOneWidget);
      expect(bars(tester), [0, closeTo(0.6, 0.001)]);
    });

    testWidgets('fills the space above the playback buttons', (tester) async {
      final app = TestApp(tester);
      await app.openReader();
      final status = tester.getRect(find.byType(ReadingStatus));
      final screen = tester.getRect(find.byType(Scaffold));
      expect(
        status.top,
        closeTo(tester.getRect(find.byTooltip('Back')).bottom, 24),
      );
      expect(
        status.bottom,
        closeTo(tester.getRect(find.byTooltip('Play')).top, 24),
      );
      expect(status.width, greaterThan(screen.width * 0.9));
    });

    testWidgets('fits a phone on its side without scrolling', (tester) async {
      final app = TestApp(tester);
      if (app.isDevice) return; // The size of a device is fixed.
      // A Pixel 10 Pro, with its status and navigation bars.
      tester.view.physicalSize = const Size(952, 426) * 2.625;
      tester.view.padding = const FakeViewPadding(top: 52 * 2.625, bottom: 24 * 2.625);
      await app.openReader(chapter: 5, word: 13);

      final status = tester.getRect(find.byType(ReadingStatus));
      for (final finder in [
        find.byType(LinearProgressIndicator).first,
        find.byType(LinearProgressIndicator).last,
        find.textContaining('left in this chapter'),
      ]) {
        expect(tester.getRect(finder).bottom, lessThan(status.bottom));
      }
    });

    testWidgets('estimates the time left from the speed', (tester) async {
      final app = TestApp(tester);
      await app.addBook(
        epub: buildEpub(chapters: {'One': '<p>${'cat ' * 600}</p>'}),
      );
      await app.launch();
      await app.tap(find.text('Numbered Book'));
      // 600 short words at 300 words per minute.
      expect(
        find.text('About 2 minutes left in this chapter'),
        findsOneWidget,
      );

      await app.run(
        () => app.container
            .read(settingsControllerProvider.notifier)
            .update(app.settings.copyWith(defaultWpm: 100)),
      );
      await app.settle();
      expect(
        find.text('About 6 minutes left in this chapter'),
        findsOneWidget,
      );

      await app.run(
        () => app.container
            .read(epubReaderControllerProvider.notifier)
            .seekToWord(590),
      );
      await app.settle();
      expect(
        find.text('Less than a minute left in this chapter'),
        findsOneWidget,
      );
    });
  });

  testWidgets('the table of contents jumps to a chapter', (tester) async {
    final app = TestApp(tester);
    await app.openReader(chapter: 1);
    await app.tap(find.byTooltip('Table of Contents'));

    // The current chapter is marked.
    final current = find.ancestor(
      of: find.byIcon(Icons.check_circle),
      matching: find.byType(ListTile),
    );
    expect(
      find.descendant(of: current, matching: find.text('Chapter 2')),
      findsOneWidget,
    );

    await app.tap(find.widgetWithText(ListTile, 'Chapter 4'));
    expect(find.text('Table of Contents'), findsNothing);
    expect(find.text('c3w0'), findsOneWidget);
  });

  testWidgets('the contents open at the current chapter', (tester) async {
    // Long titles take several lines, so the rows differ in height.
    String title(int index) =>
        'Part ${index + 1}${index.isEven ? ' of a very long story' * 4 : ''}';
    final epub = buildEpub(
      chapters: {for (var i = 0; i < 60; i++) title(i): '<p>word</p>'},
    );

    final app = TestApp(tester);
    for (final index in [0, 40, 59]) {
      await app.addBook(title: 'Book $index', epub: epub, chapter: index);
    }
    await app.launch();

    for (final index in [0, 40, 59]) {
      await app.tap(find.text('Book $index'));
      await app.tap(find.byTooltip('Table of Contents'));

      final row = find.widgetWithText(ListTile, title(index));
      expect(row.hitTestable(), findsOneWidget, reason: title(index));
      final list = tester.getRect(
        find.ancestor(of: row, matching: find.byType(Scrollable)).first,
      );
      final place = tester.getRect(row);
      // In the middle, or as close to it as the ends of the list allow.
      switch (index) {
        case 0:
          expect(place.top, closeTo(list.top, 1));
        case 59:
          expect(place.bottom, closeTo(list.bottom, 1));
        default:
          expect(place.center.dy, closeTo(list.center.dy, 1));
      }

      await app.tap(find.text('Cancel'));
      await app.tap(find.byTooltip('Back'));
    }
  });

  testWidgets('the status opens the contents; cancel keeps the place',
      (tester) async {
    final app = TestApp(tester);
    await app.openReader(chapter: 1, word: 4);
    await app.tap(find.text('Chapter 2'));
    expect(find.text('Table of Contents'), findsOneWidget);
    await app.tap(find.text('Cancel'));
    expect(app.position, (1, 4));
  });

  testWidgets('a cover picture is not in the contents', (tester) async {
    final app = TestApp(tester);
    await app.addBook(
      epub: buildEpub(
        chapters: {
          'Text/oeb_cover_r1': '<img src="cover.png"/>',
          'One': '<p>one</p>',
          'Two': '<p>two</p>',
        },
      ),
    );
    await app.launch();
    await app.tap(find.text('Numbered Book'));
    expect(find.text('1 of 2 in the contents'), findsOneWidget);
    await app.tap(find.text('1 of 2 in the contents'));
    expect(find.text('Table of Contents'), findsOneWidget);
    expect(find.textContaining('cover'), findsNothing);
  });

  testWidgets('reading starts after the cover, which is skipped both ways',
      (tester) async {
    final app = TestApp(tester);
    await app.addBook(
      epub: buildEpub(
        chapters: {
          'Cover': '<p>cover</p>',
          'Contents': '<p>contents</p>',
          'One': '<p>one</p>',
        },
      ),
    );
    await app.launch();
    await app.tap(find.text('Numbered Book'));
    expect(find.text('contents'), findsOneWidget);
    expect(enabled(tester, 'Previous chapter'), isFalse);
    await app.tap(find.byTooltip('Next chapter'));
    expect(find.text('one'), findsOneWidget);
    await app.tap(find.byTooltip('Previous chapter'));
    expect(find.text('contents'), findsOneWidget);
  });
}
