import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/database.dart';
import '../../../core/storage/database_provider.dart';

/// Represents a single reading session.
class ReadingSession {
  const ReadingSession({
    required this.id,
    required this.bookId,
    required this.startTime,
    required this.endTime,
    required this.wordsPresented,
    required this.averageWpm,
  });

  final String id;
  final String bookId;
  final DateTime startTime;
  final DateTime endTime;
  final int wordsPresented;
  final double averageWpm;

  Duration get duration => endTime.difference(startTime);
}

/// Aggregated reading statistics.
class ReadingStatistics {
  const ReadingStatistics({
    required this.totalReadingTimeMinutes,
    required this.totalWordsPresented,
    required this.averageWpm,
    required this.totalSessions,
    this.booksCompleted = 0,
    this.booksInProgress = 0,
  });

  final double totalReadingTimeMinutes;
  final int totalWordsPresented;
  final double averageWpm;
  final int totalSessions;
  final int booksCompleted;
  final int booksInProgress;
}

/// Controller for managing reading statistics.
class StatisticsController extends Notifier<List<ReadingSession>> {
  @override
  List<ReadingSession> build() {
    _loadSessions();
    return [];
  }

  AppDatabase get _db => ref.watch(databaseProvider);

  /// Load persisted sessions from the database.
  Future<void> _loadSessions() async {
    final rows = await _db.getSessions();
    // The provider may have been disposed while the query was in flight;
    // writing to `state` afterwards throws under Riverpod 3.
    if (!ref.mounted) return;
    state = rows
        .map(
          (r) => ReadingSession(
            id: r.id.toString(),
            bookId: r.bookId.toString(),
            startTime: r.startTime,
            endTime: r.endTime,
            wordsPresented: r.wordsPresented,
            averageWpm: r.averageWpm,
          ),
        )
        .toList();
  }

  /// Record a completed reading session.
  Future<void> recordSession({
    required String bookId,
    required DateTime startTime,
    required DateTime endTime,
    required int wordsPresented,
    required double averageWpm,
  }) async {
    final session = ReadingSession(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      bookId: bookId,
      startTime: startTime,
      endTime: endTime,
      wordsPresented: wordsPresented,
      averageWpm: averageWpm,
    );

    state = [...state, session];

    // Persist to the database (best-effort; in-memory rows without a real
    // book FK are skipped).
    final dbBookId = int.tryParse(bookId);
    if (dbBookId != null) {
      await _db.recordSession(
        ReadingSessionsCompanion.insert(
          bookId: dbBookId,
          startTime: startTime,
          endTime: endTime,
          wordsPresented: wordsPresented,
          averageWpm: averageWpm,
        ),
      );
    }
  }

  /// Get overall statistics across all sessions.
  ReadingStatistics getOverallStats() {
    if (state.isEmpty) {
      return const ReadingStatistics(
        totalReadingTimeMinutes: 0,
        totalWordsPresented: 0,
        averageWpm: 0,
        totalSessions: 0,
      );
    }

    final totalDurationMs = state.fold<int>(
      0,
      (sum, session) => sum + session.duration.inMilliseconds,
    );

    final totalReadingTimeMinutes = totalDurationMs / 1000 / 60;

    final totalWordsPresented = state.fold<int>(
      0,
      (sum, session) => sum + session.wordsPresented,
    );

    // Calculate weighted average WPM: total words / total minutes
    final averageWpm = totalReadingTimeMinutes > 0
        ? totalWordsPresented / totalReadingTimeMinutes
        : 0.0;

    return ReadingStatistics(
      totalReadingTimeMinutes: totalReadingTimeMinutes,
      totalWordsPresented: totalWordsPresented,
      averageWpm: averageWpm,
      totalSessions: state.length,
    );
  }

  /// Get statistics for a specific book.
  ReadingStatistics getBookStats(String bookId) {
    final bookSessions = state.where((s) => s.bookId == bookId).toList();

    if (bookSessions.isEmpty) {
      return const ReadingStatistics(
        totalReadingTimeMinutes: 0,
        totalWordsPresented: 0,
        averageWpm: 0,
        totalSessions: 0,
      );
    }

    final totalDurationMs = bookSessions.fold<int>(
      0,
      (sum, session) => sum + session.duration.inMilliseconds,
    );

    final totalReadingTimeMinutes = totalDurationMs / 1000 / 60;

    final totalWordsPresented = bookSessions.fold<int>(
      0,
      (sum, session) => sum + session.wordsPresented,
    );

    // Calculate weighted average WPM: total words / total minutes
    final averageWpm = totalReadingTimeMinutes > 0
        ? totalWordsPresented / totalReadingTimeMinutes
        : 0.0;

    return ReadingStatistics(
      totalReadingTimeMinutes: totalReadingTimeMinutes,
      totalWordsPresented: totalWordsPresented,
      averageWpm: averageWpm,
      totalSessions: bookSessions.length,
    );
  }

  /// Get recent sessions (last N sessions).
  List<ReadingSession> getRecentSessions({int limit = 10}) {
    final sorted = List<ReadingSession>.from(state)
      ..sort((a, b) => b.endTime.compareTo(a.endTime));

    return sorted.take(limit).toList();
  }

  /// Clear all statistics (for testing or reset).
  Future<void> clearAll() async {
    state = [];
    // Note: The database has no delete-all-sessions DAO; per-row deletion
    // would require a schema method. Sessions are kept in the database for
    // historical analytics; clearing only resets the in-memory view.
  }
}

/// Provider for the statistics controller.
final statisticsControllerProvider =
    NotifierProvider<StatisticsController, List<ReadingSession>>(
        StatisticsController.new);
