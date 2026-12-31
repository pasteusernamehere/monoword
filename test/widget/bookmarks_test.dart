import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:icu_kit/icu_kit.dart';
import 'package:material_ui/material_ui.dart';
import 'package:monoword/core/storage/database.dart';
import 'package:monoword/features/reader/application/epub_reader_controller.dart';

import '../helpers/test_app.dart';

void main() {
  setUpAll(IcuKit.init);

  EpubReaderState reader(WidgetTester tester) => ProviderScope.containerOf(
        tester.element(find.byType(MaterialApp)),
      ).read(epubReaderControllerProvider);

  Future<void> tap(TestApp app, WidgetTester tester, Finder finder) async {
    await tester.tap(finder);
    await app.settle(tester);
  }

  testWidgets('a bookmark records the position and time', (tester) async {
    final app = TestApp();
    final id = await app.addBook(chapter: 1, word: 5);
    await app.pump(tester);
    await app.openBook(tester);

    final before = DateTime.now().subtract(const Duration(seconds: 1));
    await tap(app, tester, find.byTooltip('Add Bookmark'));
    expect(find.text('Bookmark created'), findsOneWidget);

    final bookmark =
        (await tester.runAsync(() => app.db.getBookmarks(id)))!.single;
    expect((bookmark.chapterIndex, bookmark.wordIndex), (1, 5));
    expect(
      bookmark.createdAt.isBefore(before),
      isFalse,
      reason: 'the time of day must be stored, not just the date',
    );
  });

  testWidgets('tapping a bookmark returns to the reader at that word',
      (tester) async {
    final app = TestApp();
    final id = await app.addBook(chapter: 1);
    await app.db.addBookmark(
      BookmarksCompanion.insert(bookId: id, chapterIndex: 3, wordIndex: 7),
    );
    await app.pump(tester);
    await app.openBook(tester);
    await tap(app, tester, find.byTooltip('View Bookmarks'));
    await tap(app, tester, find.text('Chapter 4, Word 7'));
    await app.settle(tester);

    expect(find.byTooltip('Play'), findsOneWidget);
    expect(reader(tester).currentChapterIndex, 3);
    expect(reader(tester).currentWordIndex, 7);

    // There is one reader, so one step back leads to the library.
    await tap(app, tester, find.byTooltip('Back'));
    expect(find.text('Library'), findsOneWidget);
  });

  testWidgets('leaving the list without a choice keeps the position',
      (tester) async {
    final app = TestApp();
    await app.addBook(chapter: 1, word: 5);
    await app.pump(tester);
    await app.openBook(tester);
    await tap(app, tester, find.byTooltip('View Bookmarks'));
    expect(find.text('No bookmarks yet'), findsOneWidget);
    await tap(app, tester, find.byTooltip('Back'));

    expect(reader(tester).currentChapterIndex, 1);
    expect(reader(tester).currentWordIndex, 5);
  });

  testWidgets('lists only this book, newest first, and deletes',
      (tester) async {
    final app = TestApp();
    final id = await app.addBook(chapter: 1);
    final other = await app.addBook(title: 'Other');
    for (final (book, word) in [(id, 1), (id, 2), (other, 3)]) {
      await app.db.addBookmark(
        BookmarksCompanion.insert(
          bookId: book,
          chapterIndex: 0,
          wordIndex: word,
        ),
      );
    }
    await app.pump(tester);
    await app.openBook(tester);
    await tap(app, tester, find.byTooltip('View Bookmarks'));

    expect(find.textContaining('Word 3'), findsNothing);
    expect(
      tester.getTopLeft(find.text('Chapter 1, Word 2')).dy,
      lessThan(tester.getTopLeft(find.text('Chapter 1, Word 1')).dy),
    );

    await tap(app, tester, find.byTooltip('Delete bookmark').first);
    expect(find.text('Chapter 1, Word 2'), findsNothing);
    expect(find.text('Chapter 1, Word 1'), findsOneWidget);
    expect(
      await tester.runAsync(() => app.db.getBookmarks(id)),
      hasLength(1),
    );
  });
}
