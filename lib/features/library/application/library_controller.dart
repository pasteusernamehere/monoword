import 'dart:developer' as developer;
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/database.dart';
import '../../../core/storage/database_provider.dart';
import '../../../core/platform/providers.dart';
import '../../../core/platform/document_storage.dart';

/// State for the library controller.
class LibraryState {
  const LibraryState({
    required this.books,
    required this.isLoading,
    this.hasError = false,
  });

  final List<LibraryBook> books;
  final bool isLoading;

  /// Whether the books could not be loaded.
  final bool hasError;

  LibraryState copyWith({
    List<LibraryBook>? books,
    bool? isLoading,
    bool hasError = false,
  }) {
    return LibraryState(
      books: books ?? this.books,
      isLoading: isLoading ?? this.isLoading,
      hasError: hasError,
    );
  }
}

/// Represents a book in the library.
class LibraryBook {
  const LibraryBook({
    required this.id,
    required this.title,
    required this.author,
    this.coverImageBytes,
    this.progressPercent,
  });

  final String id;
  /// Empty if the book does not name one.
  final String title;
  final String? author;
  final Uint8List? coverImageBytes; // Stored directly in DB for instant loading

  /// Share of the book that has been read (0 to 100), or null if unread.
  final double? progressPercent;
}

/// Controller for managing the library state.
class LibraryController extends Notifier<LibraryState> {
  @override
  LibraryState build() => const LibraryState(books: [], isLoading: false);

  AppDatabase get _db => ref.read(databaseProvider);
  DocumentStorage get _documentStorage => ref.read(documentStorageProvider);

  /// Load all books from the database.
  Future<void> loadBooks() async {
    state = state.copyWith(isLoading: true);

    try {
      final books = [
        for (final (book, progress) in await _db.getLibrary())
          LibraryBook(
            id: book.id.toString(),
            title: book.title,
            author: book.author,
            coverImageBytes: book.coverImageBytes,
            progressPercent: progress?.percent,
          ),
      ];

      // The provider may have been disposed while the query was in flight;
      // writing to `state` afterwards throws under Riverpod 3.
      if (!ref.mounted) return;
      state = state.copyWith(books: books, isLoading: false);
    } catch (e, stackTrace) {
      // Log the error for debugging
      developer.log('Error loading books: $e', name: 'LibraryController', error: e, stackTrace: stackTrace);

      if (!ref.mounted) return;
      state = state.copyWith(isLoading: false, hasError: true);
    }
  }

  /// Remove a book from the library.
  Future<void> removeBook(String bookId) async {
    final id = int.tryParse(bookId);
    if (id == null) return;

    // Get the book to find its storage keys
    final book = await _db.getBook(id);
    if (book == null) return;

    // Delete the book from database (this also deletes related progress and bookmarks)
    await _db.deleteBook(id);

    try {
      await _documentStorage.deleteDocument(book.storageKey);
    } catch (e) {
      // The book is gone from the library; a leftover file does no harm.
      developer.log('Error deleting file of book $id: $e', name: 'LibraryController', error: e);
    }

    // Reload the library to reflect the deletion
    await loadBooks();
  }
}

/// Provider for the library controller.
final libraryControllerProvider =
    NotifierProvider<LibraryController, LibraryState>(LibraryController.new);
