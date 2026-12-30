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
    this.coverImagePath,
    this.coverImageBytes,
    this.lastOpenedAt,
    this.progressPercent,
  });

  final String id;
  final String title;
  final String author;
  final String? coverImagePath;
  final Uint8List? coverImageBytes; // Stored directly in DB for instant loading
  final DateTime? lastOpenedAt;
  final double? progressPercent;
}

/// Controller for managing the library state.
class LibraryController extends Notifier<LibraryState> {
  @override
  LibraryState build() => const LibraryState(books: [], isLoading: false);

  AppDatabase get _db => ref.watch(databaseProvider);
  DocumentStorage get _documentStorage => ref.watch(documentStorageProvider);

  /// Load all books from the database.
  Future<void> loadBooks() async {
    state = state.copyWith(isLoading: true, error: null);

    try {
      final books = await _db.getAllBooks();

      // Load progress for each book
      final booksWithProgress = await Future.wait(
        books.map((book) async {
          final progress = await _db.getProgress(book.id);

          return LibraryBook(
            id: book.id.toString(),
            title: book.title,
            author: book.author ?? 'Unknown Author',
            coverImagePath: book.coverImagePath,
            coverImageBytes: book.coverImageBytes,
            lastOpenedAt: progress?.updatedAt,
            progressPercent: _calculateProgress(progress),
          );
        }),
      );

      state = state.copyWith(books: booksWithProgress, isLoading: false);
    } catch (e, stackTrace) {
      // Log the error for debugging
      developer.log('Error loading books: $e', name: 'LibraryController', error: e, stackTrace: stackTrace);

      // The provider may have been disposed while the queries were in flight;
      // writing to `state` afterwards throws under Riverpod 3.
      if (!ref.mounted) return;
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  /// Calculate reading progress percentage.
  double? _calculateProgress(ReadingProgressData? progress) {
    if (progress == null) return null;

    // Simple calculation based on chapter and word index
    // In a real app, you'd want to track total chapters/words
    final chapterProgress = progress.chapterIndex * 10.0; // Assume ~10 chapters
    final wordProgress =
        (progress.wordIndex / 1000.0) * 5.0; // Assume ~1000 words per chapter

    return (chapterProgress + wordProgress).clamp(0.0, 100.0);
  }

  /// Remove a book from the library.
  Future<void> removeBook(String bookId) async {
    final id = int.tryParse(bookId);
    if (id == null) return;

    // Get the book to find its storage keys
    final book = await _db.getBook(id);
    if (book == null) return;

    // Delete the book from database (this also deletes related progress, bookmarks, sessions)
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
