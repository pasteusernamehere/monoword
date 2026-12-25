import 'package:flutter_test/flutter_test.dart';

import 'package:rsvp_reader/features/bookmarks/application/bookmark_controller.dart';

void main() {
  group('BookmarkController', () {
    late BookmarkController controller;

    setUp(() {
      controller = BookmarkController();
    });

    test('can create a bookmark', () async {
      await controller.addBookmark(
        bookId: 'book1',
        chapterIndex: 2,
        wordIndex: 100,
        description: 'Important passage',
      );

      final bookmarks = controller.getBookmarks('book1');
      
      expect(bookmarks.length, equals(1));
      expect(bookmarks[0].bookId, equals('book1'));
      expect(bookmarks[0].chapterIndex, equals(2));
      expect(bookmarks[0].wordIndex, equals(100));
      expect(bookmarks[0].description, equals('Important passage'));
    });

    test('can list bookmarks for a specific book', () async {
      await controller.addBookmark(
        bookId: 'book1',
        chapterIndex: 1,
        wordIndex: 50,
      );
      await controller.addBookmark(
        bookId: 'book1',
        chapterIndex: 2,
        wordIndex: 100,
      );
      await controller.addBookmark(
        bookId: 'book2',
        chapterIndex: 1,
        wordIndex: 75,
      );

      final book1Bookmarks = controller.getBookmarks('book1');
      final book2Bookmarks = controller.getBookmarks('book2');

      expect(book1Bookmarks.length, equals(2));
      expect(book2Bookmarks.length, equals(1));
    });

    test('can delete a bookmark', () async {
      await controller.addBookmark(
        bookId: 'book1',
        chapterIndex: 1,
        wordIndex: 50,
      );

      final bookmarks = controller.getBookmarks('book1');
      expect(bookmarks.length, equals(1));

      await controller.deleteBookmark(bookmarks[0].id);

      final afterDelete = controller.getBookmarks('book1');
      expect(afterDelete.length, equals(0));
    });

    test('can update bookmark description', () async {
      await controller.addBookmark(
        bookId: 'book1',
        chapterIndex: 1,
        wordIndex: 50,
      );

      final bookmarks = controller.getBookmarks('book1');
      final bookmarkId = bookmarks[0].id;

      await controller.updateBookmarkDescription(bookmarkId, 'Updated description');

      final updated = controller.getBookmark(bookmarkId);
      expect(updated?.description, equals('Updated description'));
    });

    test('can get bookmark by ID', () async {
      await controller.addBookmark(
        bookId: 'book1',
        chapterIndex: 1,
        wordIndex: 50,
      );

      final bookmarks = controller.getBookmarks('book1');
      final bookmarkId = bookmarks[0].id;

      final retrieved = controller.getBookmark(bookmarkId);
      
      expect(retrieved, isNotNull);
      expect(retrieved!.id, equals(bookmarkId));
    });

    test('returns null for non-existent bookmark', () {
      final result = controller.getBookmark('nonexistent_id');
      expect(result, isNull);
    });

    test('handles bookmarks without description', () async {
      await controller.addBookmark(
        bookId: 'book1',
        chapterIndex: 1,
        wordIndex: 50,
      );

      final bookmarks = controller.getBookmarks('book1');
      
      expect(bookmarks[0].description, isNull);
    });

    test('creates unique IDs for each bookmark', () async {
      await controller.addBookmark(
        bookId: 'book1',
        chapterIndex: 1,
        wordIndex: 50,
      );
      
      // Small delay to ensure different timestamp
      await Future.delayed(const Duration(milliseconds: 10));
      
      await controller.addBookmark(
        bookId: 'book1',
        chapterIndex: 2,
        wordIndex: 100,
      );

      final bookmarks = controller.getBookmarks('book1');
      
      expect(bookmarks.length, equals(2));
      expect(bookmarks[0].id, isNot(equals(bookmarks[1].id)));
    });
  });
}
