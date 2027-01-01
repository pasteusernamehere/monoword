import 'package:drift/drift.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monoword/core/storage/database.dart';

/// The rules that the database keeps itself, whatever the code above it does.
void main() {
  late AppDatabase db;
  late int book;

  setUp(() async {
    db = AppDatabase.forTesting();
    book = await db.insertBook(
      BooksCompanion.insert(title: 'Book', storageKey: 'a', contentHash: 'a'),
    );
  });
  tearDown(() => db.close());

  ReadingProgressCompanion progress(int bookId, {int word = 0}) =>
      ReadingProgressCompanion.insert(bookId: bookId, wordIndex: Value(word));

  BookmarksCompanion bookmark(int bookId) => BookmarksCompanion.insert(
        bookId: bookId,
        chapterIndex: 0,
        wordIndex: 0,
      );

  test('deleting a book deletes its progress and bookmarks, and no others',
      () async {
    final other = await db.insertBook(
      BooksCompanion.insert(title: 'Other', storageKey: 'b', contentHash: 'b'),
    );
    for (final id in [book, other]) {
      await db.saveProgress(progress(id));
      await db.addBookmark(bookmark(id));
    }

    await db.deleteBook(book);

    expect((await db.getAllBooks()).map((row) => row.id), [other]);
    final positions = await db.select(db.readingProgress).get();
    expect(positions.map((row) => row.bookId), [other]);
    final bookmarks = await db.select(db.bookmarks).get();
    expect(bookmarks.map((row) => row.bookId), [other]);
  });

  test('progress and bookmarks need a book', () async {
    await expectLater(
      db.into(db.readingProgress).insert(progress(book + 1)),
      throwsA(anything),
    );
    await expectLater(db.addBookmark(bookmark(book + 1)), throwsA(anything));
  });

  test('a book has one position, which saving replaces', () async {
    await db.saveProgress(progress(book, word: 3));
    await db.saveProgress(progress(book, word: 7));
    expect((await db.getProgress(book))!.wordIndex, 7);
    expect(await db.getLibrary(), hasLength(1));

    await expectLater(
      db.into(db.readingProgress).insert(progress(book)),
      throwsA(anything),
    );
  });

  test('the position in a book that was deleted is not saved', () async {
    await db.deleteBook(book);
    await db.saveProgress(progress(book));
    expect(await db.select(db.readingProgress).get(), isEmpty);
  });
}
