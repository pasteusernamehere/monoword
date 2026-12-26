import 'package:flutter_riverpod/flutter_riverpod.dart';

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
class StatisticsController extends StateNotifier<List<ReadingSession>> {
  StatisticsController() : super([]);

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
    // TODO: Persist to database in future task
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

    final averageWpm =
        state.fold<double>(0, (sum, session) => sum + session.averageWpm) /
        state.length;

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

    final averageWpm =
        bookSessions.fold<double>(
          0,
          (sum, session) => sum + session.averageWpm,
        ) /
        bookSessions.length;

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
  void clearAll() {
    state = [];
    // TODO: Clear from database in future task
  }
}

/// Provider for the statistics controller.
final statisticsControllerProvider =
    StateNotifierProvider<StatisticsController, List<ReadingSession>>((ref) {
      return StatisticsController();
    });
