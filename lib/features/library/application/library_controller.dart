import 'package:flutter_riverpod/flutter_riverpod.dart';

/// State for the library controller.
class LibraryState {
  const LibraryState({
    required this.books,
    required this.isLoading,
  });

  final List<LibraryBook> books;
  final bool isLoading;

  LibraryState copyWith({
    List<LibraryBook>? books,
    bool? isLoading,
  }) {
    return LibraryState(
      books: books ?? this.books,
      isLoading: isLoading ?? this.isLoading,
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
    this.lastOpenedAt,
    this.progressPercent,
  });

  final String id;
  final String title;
  final String author;
  final String? coverImagePath;
  final DateTime? lastOpenedAt;
  final double? progressPercent;
}

/// Controller for managing the library state.
class LibraryController extends StateNotifier<LibraryState> {
  LibraryController() : super(const LibraryState(books: [], isLoading: false));

  /// Load all books from the database.
  Future<void> loadBooks() async {
    // TODO: Implement database query in Task 3.6
    state = state.copyWith(isLoading: true);
    
    // For now, return empty list
    await Future.delayed(const Duration(milliseconds: 100));
    
    state = state.copyWith(books: [], isLoading: false);
  }

  /// Add a newly imported book to the library.
  void addBook(LibraryBook book) {
    final updatedBooks = [...state.books, book];
    state = state.copyWith(books: updatedBooks);
  }

  /// Remove a book from the library.
  void removeBook(String bookId) {
    final updatedBooks = state.books.where((b) => b.id != bookId).toList();
    state = state.copyWith(books: updatedBooks);
  }
}

/// Provider for the library controller.
final libraryControllerProvider =
    StateNotifierProvider<LibraryController, LibraryState>((ref) {
  return LibraryController();
});
