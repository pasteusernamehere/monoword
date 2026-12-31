import 'package:flutter_test/flutter_test.dart';
import 'package:monoword/core/storage/database.dart';

import '../helpers/test_app.dart';

void main() {
  Future<void> addBookmark(TestApp app, int book, int chapter, int word) =>
      app.run(
        () => app.db.addBookmark(
          BookmarksCompanion.insert(
            bookId: book,
            chapterIndex: chapter,
            wordIndex: word,
          ),
        ),
      );

  testWidgets('adding a bookmark records the position and time',
      (tester) async {
    final app = TestApp(tester);
    final id = await app.openReader(chapter: 1, word: 5);

    final before = DateTime.now().subtract(const Duration(seconds: 1));
    await tester.tap(find.byTooltip('Add Bookmark'));
    await app.pumpUntil(
      () => find.text('Bookmark created').evaluate().isNotEmpty,
    );
    expect(find.text('Bookmark created'), findsOneWidget);

    final bookmark = (await app.run(() => app.db.getBookmarks(id))).single;
    expect((bookmark.chapterIndex, bookmark.wordIndex), (1, 5));
    expect(
      bookmark.createdAt.isBefore(before),
      isFalse,
      reason: 'the time of day must be stored, not just the date',
    );
    await app.settle();
    await app.tap(find.byTooltip('View Bookmarks'));
    expect(find.text('Chapter 2, Word 5'), findsOneWidget);
    expect(find.textContaining('Today at'), findsOneWidget);
  });

  testWidgets('tapping a bookmark returns to the reader at that word',
      (tester) async {
    final app = TestApp(tester);
    final id = await app.openReader();
    await addBookmark(app, id, 3, 7);
    await app.tap(find.byTooltip('View Bookmarks'));
    await app.tap(find.text('Chapter 4, Word 7'));

    expect(app.position, (3, 7));
    expect(find.text('c3w7'), findsOneWidget);

    // There is one reader, so one step back leads to the library.
    await app.tap(find.byTooltip('Back'));
    expect(find.text('Library'), findsOneWidget);
  });

  testWidgets('leaving the list without a choice keeps the position',
      (tester) async {
    final app = TestApp(tester);
    await app.openReader(chapter: 1, word: 5);
    await app.tap(find.byTooltip('View Bookmarks'));
    expect(find.text('No bookmarks yet'), findsOneWidget);
    await app.tap(find.byTooltip('Back'));
    expect(app.position, (1, 5));
  });

  testWidgets('lists only this book, newest first, and deletes',
      (tester) async {
    final app = TestApp(tester);
    final id = await app.openReader();
    final other = await app.addBook(title: 'Other');
    await addBookmark(app, id, 0, 1);
    await addBookmark(app, id, 0, 2);
    await addBookmark(app, other, 0, 3);
    await app.tap(find.byTooltip('View Bookmarks'));

    expect(find.textContaining('Word 3'), findsNothing);
    expect(
      tester.getTopLeft(find.text('Chapter 1, Word 2')).dy,
      lessThan(tester.getTopLeft(find.text('Chapter 1, Word 1')).dy),
    );

    await app.tap(find.byTooltip('Delete bookmark').first);
    expect(find.text('Chapter 1, Word 2'), findsNothing);
    expect(find.text('Chapter 1, Word 1'), findsOneWidget);
    expect(await app.run(() => app.db.getBookmarks(id)), hasLength(1));
  });
}
