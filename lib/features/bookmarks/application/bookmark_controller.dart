import 'package:flutter_riverpod/flutter_riverpod.dart';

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

  final String id;
  final String bookId;
  final int chapterIndex;
  final int wordIndex;
  final String? description;
  final DateTime createdAt;

  Bookmark copyWith({
    String? id,
    String? bookId,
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
  BookmarkController() : super([]);

  /// Add a new bookmark at the specified position.
  Future<void> addBookmark({
    required String bookId,
    required int chapterIndex,
    required int wordIndex,
    String? description,
  }) async {
    final bookmark = Bookmark(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      bookId: bookId,
      chapterIndex: chapterIndex,
      wordIndex: wordIndex,
      description: description,
      createdAt: DateTime.now(),
    );

    state = [...state, bookmark];
    // TODO: Persist to database in future task
  }

  /// Get all bookmarks for a specific book.
  List<Bookmark> getBookmarks(String bookId) {
    return state.where((bookmark) => bookmark.bookId == bookId).toList();
  }

  /// Delete a bookmark by ID.
  Future<void> deleteBookmark(String bookmarkId) async {
    state = state.where((bookmark) => bookmark.id != bookmarkId).toList();
    // TODO: Remove from database in future task
  }

  /// Update a bookmark's description.
  Future<void> updateBookmarkDescription(String bookmarkId, String? description) async {
    state = state.map((bookmark) {
      if (bookmark.id == bookmarkId) {
        return bookmark.copyWith(description: description);
      }
      return bookmark;
    }).toList();
    // TODO: Update in database in future task
  }

  /// Get a bookmark by ID.
  Bookmark? getBookmark(String bookmarkId) {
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
  return BookmarkController();
});
