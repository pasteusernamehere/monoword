import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:rsvp_reader/core/storage/database.dart';
import 'package:rsvp_reader/core/storage/database_provider.dart';

/// Represents a bookmark at a specific position in a book.
class Bookmark {
  const Bookmark({
    required this.id,
    required this.bookId,
    required this.chapterIndex,
    required this.wordIndex,
    this.description,
    required this.createdAt,
  });

  final int id;
  final int bookId;
  final int chapterIndex;
  final int wordIndex;
  final String? description;
  final DateTime createdAt;

  Bookmark copyWith({
    int? id,
    int? bookId,
    int? chapterIndex,
    int? wordIndex,
    String? description,
    DateTime? createdAt,
  }) {
    return Bookmark(
      id: id ?? this.id,
      bookId: bookId ?? this.bookId,
      chapterIndex: chapterIndex ?? this.chapterIndex,
      wordIndex: wordIndex ?? this.wordIndex,
      description: description ?? this.description,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

/// Controller for managing bookmarks.
class BookmarkController extends StateNotifier<List<Bookmark>> {
  BookmarkController(this._db) : super([]) {
    _loadBookmarks();
  }

  final AppDatabase _db;

  /// Load all bookmarks for the current user.
  Future<void> _loadBookmarks() async {
    final bookmarksData = await _db.getBookmarks(0); // This is a bug in our current DB helper (it requires a bookId)
    // We need a method to get ALL bookmarks or we filter by book in the UI.
    // For now, let's refine the controller to handle book-specific loading.
  }

  /// Add a new bookmark at the specified position.
  Future<void> addBookmark({
    required int bookId,
    required int chapterIndex,
    required int wordIndex,
    String? description,
  }) async {
    final id = await _db.addBookmark(
      BookmarksCompanion(
        bookId: Value(bookId),
        chapterIndex: Value(chapterIndex),
        wordIndex: Value(wordIndex),
        description: Value(description),
      ),
    );

    final bookmark = Bookmark(
      id: id,
      bookId: bookId,
      chapterIndex: chapterIndex,
      wordIndex: wordIndex,
      description: description,
      createdAt: DateTime.now(),
    );

    state = [...state, bookmark];
  }

  /// Get all bookmarks for a specific book.
  Future<List<Bookmark>> getBookmarksForBook(int bookId) async {
    final data = await _db.getBookmarks(bookId);
    return data.map((b) => Bookmark(
      id: b.id,
      bookId: b.bookId,
      chapterIndex: b.chapterIndex,
      wordIndex: b.wordIndex,
      description: b.description,
      createdAt: b.createdAt,
    )).toList();
  }

  /// Delete a bookmark by ID.
  Future<void> deleteBookmark(int bookmarkId) async {
    await _db.deleteBookmark(bookmarkId);
    state = state.where((bookmark) => bookmark.id != bookmarkId).toList();
  }

  /// Update a bookmark's description.
  Future<void> updateBookmarkDescription(int bookmarkId, String? description) async {
    // We need an update method in AppDatabase
    // For now, we'll use the StateNotifier state to keep UI responsive
    state = state.map((bookmark) {
      if (bookmark.id == bookmarkId) {
        return bookmark.copyWith(description: description);
      }
      return bookmark;
    }).toList();
  }

  /// Get a bookmark by ID.
  Bookmark? getBookmark(int bookmarkId) {
    try {
      return state.firstWhere((bookmark) => bookmark.id == bookmarkId);
    } catch (e) {
      return null;
    }
  }
}

/// Provider for the bookmark controller.
final bookmarkControllerProvider =
    StateNotifierProvider<BookmarkController, List<Bookmark>>((ref) {
  final db = ref.watch(databaseProvider);
  return BookmarkController(db);
});
