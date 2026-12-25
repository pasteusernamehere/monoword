import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:rsvp_reader/core/storage/database.dart';
import 'package:rsvp_reader/core/storage/database_provider.dart';
import 'package:drift/drift.dart' show Value;

/// Represents reading progress for a book.
class ReadingProgress {
  const ReadingProgress({
    required this.bookId,
    required this.chapterIndex,
    required this.wordIndex,
    this.cfi,
    required this.updatedAt,
  });

  final int bookId;
  final int chapterIndex;
  final int wordIndex;
  final String? cfi;
  final DateTime updatedAt;

  ReadingProgress copyWith({
    int? bookId,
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
abstract class ProgressRepository {
  /// Save or update reading progress for a book.
  Future<void> saveProgress({
    required int bookId,
    required int chapterIndex,
    required int wordIndex,
    String? cfi,
  });

  /// Load reading progress for a book.
  /// 
  /// Returns null if no progress exists for the book.
  Future<ReadingProgress?> loadProgress(int bookId);

  /// Create an in-memory repository for testing.
  factory ProgressRepository.inMemory() {
    return _InMemoryProgressRepository();
  }
}

/// Database-backed implementation of ProgressRepository.
class DatabaseProgressRepository implements ProgressRepository {
  final AppDatabase _db;

  DatabaseProgressRepository(this._db);

  @override
  Future<void> saveProgress({
    required int bookId,
    required int chapterIndex,
    required int wordIndex,
    String? cfi,
  }) async {
    await _db.saveProgress(
      ReadingProgressCompanion(
        bookId: Value(bookId),
        chapterIndex: Value(chapterIndex),
        wordIndex: Value(wordIndex),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  @override
  Future<ReadingProgress?> loadProgress(int bookId) async {
    final data = await _db.getProgress(bookId);
    if (data == null) return null;
    
    return ReadingProgress(
      bookId: data.bookId,
      chapterIndex: data.chapterIndex,
      wordIndex: data.wordIndex,
      cfi: null, // Drift schema doesn't have CFI yet, keeping it null
      updatedAt: data.updatedAt,
    );
  }
}

/// In-memory implementation of ProgressRepository for testing.
class _InMemoryProgressRepository implements ProgressRepository {
  final Map<int, ReadingProgress> _progress = {};

  @override
  Future<void> saveProgress({
    required int bookId,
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
  Future<ReadingProgress?> loadProgress(int bookId) async {
    return _progress[bookId];
  }
}

