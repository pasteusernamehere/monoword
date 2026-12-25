import 'package:flutter_test/flutter_test.dart';
import 'package:drift/native.dart';

import 'package:rsvp_reader/core/storage/database.dart';
import 'package:rsvp_reader/features/bookmarks/application/bookmark_controller.dart';

void main() {
  group('BookmarkController', () {
    late BookmarkController controller;
    late AppDatabase db;

    setUp(() async {
      db = AppDatabase.forTesting();
      controller = BookmarkController(db);
    });

    tearDown(() async {
      await db.close();
    });

    test('can create a bookmark', () async {
      await controller.addBookmark(
        bookId: 1,
        chapterIndex: 2,
        wordIndex: 100,
        description: 'Important passage',
      );

      final bookmarks = await controller.getBookmarksForBook(1);
      
      expect(bookmarks.length, equals(1));
      expect(bookmarks[0].bookId, equals(1));
      expect(bookmarks[0].chapterIndex, equals(2));
      expect(bookmarks[0].wordIndex, equals(100));
      expect(bookmarks[0].description, equals('Important passage'));
    });

    test('can list bookmarks for a specific book', () async {
      await controller.addBookmark(
        bookId: 1,
        chapterIndex: 1,
        wordIndex: 50,
      );
      await controller.addBookmark(
        bookId: 1,
        chapterIndex: 2,
        wordIndex: 100,
      );
      await controller.addBookmark(
        bookId: 2,
        chapterIndex: 1,
        wordIndex: 75,
      );

      final book1Bookmarks = await controller.getBookmarksForBook(1);
      final book2Bookmarks = await controller.getBookmarksForBook(2);

      expect(book1Bookmarks.length, equals(2));
      expect(book2Bookmarks.length, equals(1));
    });

    test('can delete a bookmark', () async {
      await controller.addBookmark(
        bookId: 1,
        chapterIndex: 1,
        wordIndex: 50,
      );

      final bookmarks = await controller.getBookmarksForBook(1);
      expect(bookmarks.length, equals(1));

      await controller.deleteBookmark(bookmarks[0].id);

      final afterDelete = await controller.getBookmarksForBook(1);
      expect(afterDelete.length, equals(0));
    });

    test('can update bookmark description', () async {
      await controller.addBookmark(
        bookId: 1,
        chapterIndex: 1,
        wordIndex: 50,
      );

      final bookmarks = await controller.getBookmarksForBook(1);
      final bookmarkId = bookmarks[0].id;

      await controller.updateBookmarkDescription(bookmarkId, 'Updated description');

      final updated = await controller.getBookmarkById(bookmarkId);
      expect(updated?.description, equals('Updated description'));
    });

    test('can get bookmark by ID', () async {
      await controller.addBookmark(
        bookId: 1,
        chapterIndex: 1,
        wordIndex: 50,
      );

      final bookmarks = await controller.getBookmarksForBook(1);
      final bookmarkId = bookmarks[0].id;

      final retrieved = await controller.getBookmarkById(bookmarkId);
      
      expect(retrieved, isNotNull);
      expect(retrieved!.id, equals(bookmarkId));
    });

    test('returns null for non-existent bookmark', () async {
      final result = await controller.getBookmarkById(999);
      expect(result, isNull);
    });

    test('handles bookmarks without description', () async {
      await controller.addBookmark(
        bookId: 1,
        chapterIndex: 1,
        wordIndex: 50,
      );

      final bookmarks = await controller.getBookmarksForBook(1);
      
      expect(bookmarks[0].description, isNull);
    });

    test('creates unique IDs for each bookmark', () async {
      await controller.addBookmark(
        bookId: 1,
        chapterIndex: 1,
        wordIndex: 50,
      );
      
      // Small delay to ensure different timestamp
      await Future.delayed(const Duration(milliseconds: 10));
      
      await controller.addBookmark(
        bookId: 1,
        chapterIndex: 2,
        wordIndex: 100,
      );

      final bookmarks = await controller.getBookmarksForBook(1);
      
      expect(bookmarks.length, equals(2));
      expect(bookmarks[0].id, isNot(equals(bookmarks[1].id)));
    });
  });
}
