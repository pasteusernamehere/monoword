import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/database.dart';
import '../../../core/storage/database_provider.dart';

/// Holds the bookmarks of the book whose list was opened last, newest first.
class BookmarkController extends Notifier<List<Bookmark>> {
  @override
  List<Bookmark> build() => const [];

  AppDatabase get _db => ref.read(databaseProvider);

  /// Load the bookmarks of a book.
  Future<void> load(int bookId) async {
    final bookmarks = await _db.getBookmarks(bookId);
    if (ref.mounted) state = bookmarks;
  }

  /// Bookmark a position.
  Future<void> addBookmark({
    required int bookId,
    required int chapterIndex,
    required int wordIndex,
    String? description,
  }) async {
    await _db.addBookmark(
      BookmarksCompanion.insert(
        bookId: bookId,
        chapterIndex: chapterIndex,
        wordIndex: wordIndex,
        description: Value(description),
        // The column's default only records the date.
        createdAt: Value(DateTime.now()),
      ),
    );
    await load(bookId);
  }

  /// Delete a bookmark.
  Future<void> deleteBookmark(int id) async {
    await _db.deleteBookmark(id);
    if (!ref.mounted) return;
    state = [
      for (final bookmark in state)
        if (bookmark.id != id) bookmark,
    ];
  }
}

/// Provider for the bookmark controller.
final bookmarkControllerProvider =
    NotifierProvider<BookmarkController, List<Bookmark>>(BookmarkController.new);
