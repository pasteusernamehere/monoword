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
    this.error,
  });

  final List<LibraryBook> books;
  final bool isLoading;
  final String? error;

  LibraryState copyWith({
    List<LibraryBook>? books,
    bool? isLoading,
    String? error,
  }) {
    return LibraryState(
      books: books ?? this.books,
      isLoading: isLoading ?? this.isLoading,
      error: error,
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
  final String title;
  final String author;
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
    state = state.copyWith(isLoading: true, error: null);

    try {
      final books = [
        for (final (book, progress) in await _db.getLibrary())
          LibraryBook(
            id: book.id.toString(),
            title: book.title,
            author: book.author ?? 'Unknown Author',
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
      state = state.copyWith(isLoading: false, error: e.toString());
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

    // Delete the EPUB file and cover image from storage
    try {
      // Delete EPUB file
      await _documentStorage.deleteDocument(book.storageKey);
      
      // Delete cover image if it exists
      if (book.coverImagePath != null) {
        await _documentStorage.deleteDocument(book.coverImagePath!);
      }
    } catch (e) {
      // Log error but continue - database deletion is more important
      developer.log('Error deleting files for book $id: $e', name: 'LibraryController', error: e);
    }

    // Reload the library to reflect the deletion
    await loadBooks();
  }
}

/// Provider for the library controller.
final libraryControllerProvider =
    NotifierProvider<LibraryController, LibraryState>(LibraryController.new);
