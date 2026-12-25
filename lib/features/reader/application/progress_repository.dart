/// Represents reading progress for a book.
class ReadingProgress {
  const ReadingProgress({
    required this.bookId,
    required this.chapterIndex,
    required this.wordIndex,
    this.cfi,
    required this.updatedAt,
  });

  final String bookId;
  final int chapterIndex;
  final int wordIndex;
  final String? cfi;
  final DateTime updatedAt;

  ReadingProgress copyWith({
    String? bookId,
    int? chapterIndex,
    int? wordIndex,
    String? cfi,
    DateTime? updatedAt,
  }) {
    return ReadingProgress(
      bookId: bookId ?? this.bookId,
      chapterIndex: chapterIndex ?? this.chapterIndex,
      wordIndex: wordIndex ?? this.wordIndex,
      cfi: cfi ?? this.cfi,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

/// Repository for saving and loading reading progress.
/// 
/// Provides an in-memory implementation for testing and a future
/// database-backed implementation for production use.
abstract class ProgressRepository {
  /// Save or update reading progress for a book.
  Future<void> saveProgress({
    required String bookId,
    required int chapterIndex,
    required int wordIndex,
    String? cfi,
  });

  /// Load reading progress for a book.
  /// 
  /// Returns null if no progress exists for the book.
  Future<ReadingProgress?> loadProgress(String bookId);

  /// Create an in-memory repository for testing.
  factory ProgressRepository.inMemory() {
    return _InMemoryProgressRepository();
  }
}

/// In-memory implementation of ProgressRepository for testing.
class _InMemoryProgressRepository implements ProgressRepository {
  final Map<String, ReadingProgress> _progress = {};

  @override
  Future<void> saveProgress({
    required String bookId,
    required int chapterIndex,
    required int wordIndex,
    String? cfi,
  }) async {
    _progress[bookId] = ReadingProgress(
      bookId: bookId,
      chapterIndex: chapterIndex,
      wordIndex: wordIndex,
      cfi: cfi,
      updatedAt: DateTime.now(),
    );
  }

  @override
  Future<ReadingProgress?> loadProgress(String bookId) async {
    return _progress[bookId];
  }
}
