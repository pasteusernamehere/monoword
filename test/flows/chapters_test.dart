import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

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

  testWidgets('the indicator shows real progress', (tester) async {
    final app = TestApp(tester);
    await app.openReader(chapter: 5);
    expect(find.text('Chapter: 0%'), findsOneWidget);
    expect(find.text('Book: 50%'), findsOneWidget);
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

  testWidgets('the indicator opens the contents; cancel keeps the place',
      (tester) async {
    final app = TestApp(tester);
    await app.openReader(chapter: 1, word: 4);
    await app.tap(find.text('Chapter 2'));
    expect(find.text('Table of Contents'), findsOneWidget);
    await app.tap(find.text('Cancel'));
    expect(app.position, (1, 4));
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
