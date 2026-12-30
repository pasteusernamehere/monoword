import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:monoword/core/storage/database.dart';
import 'package:monoword/core/storage/database_provider.dart';
import 'package:monoword/features/reading_statistics/application/statistics_controller.dart';

void main() {
  group('StatisticsController', () {
    late ProviderContainer container;
    late StatisticsController controller;
    late AppDatabase db;

    setUp(() async {
      db = AppDatabase.forTesting();
      container = ProviderContainer(
        overrides: [databaseProvider.overrideWithValue(db)],
      );
      addTearDown(container.dispose);
      controller = container.read(statisticsControllerProvider.notifier);
    });

    tearDown(() async {
      await db.close();
    });

    test('records a reading session', () async {
      final startTime = DateTime.now().subtract(const Duration(minutes: 10));
      final endTime = DateTime.now();

      await controller.recordSession(
        bookId: 'book1',
        startTime: startTime,
        endTime: endTime,
        wordsPresented: 1500,
        averageWpm: 300,
      );

      expect(controller.state.length, equals(1));
      expect(controller.state[0].bookId, equals('book1'));
      expect(controller.state[0].wordsPresented, equals(1500));
    });

    test('aggregates overall statistics correctly', () async {
      final now = DateTime.now();

      // Session 1: 10 minutes, 1500 words
      await controller.recordSession(
        bookId: 'book1',
        startTime: now.subtract(const Duration(minutes: 20)),
        endTime: now.subtract(const Duration(minutes: 10)),
        wordsPresented: 1500,
        averageWpm: 300,
      );

      // Session 2: 5 minutes, 750 words
      await controller.recordSession(
        bookId: 'book1',
        startTime: now.subtract(const Duration(minutes: 5)),
        endTime: now,
        wordsPresented: 750,
        averageWpm: 300,
      );

      final stats = controller.getOverallStats();

      expect(stats.totalSessions, equals(2));
      expect(stats.totalWordsPresented, equals(2250));
      // Weighted average: 2250 words / 15 minutes = 150 WPM
      expect(stats.averageWpm, closeTo(150, 0.1));
      expect(stats.totalReadingTimeMinutes, closeTo(15, 0.1)); // ~15 minutes
    });

    test('calculates statistics for specific book', () async {
      final now = DateTime.now();

      await controller.recordSession(
        bookId: 'book1',
        startTime: now.subtract(const Duration(minutes: 10)),
        endTime: now,
        wordsPresented: 1000,
        averageWpm: 250,
      );

      await controller.recordSession(
        bookId: 'book2',
        startTime: now.subtract(const Duration(minutes: 20)),
        endTime: now.subtract(const Duration(minutes: 15)),
        wordsPresented: 500,
        averageWpm: 300,
      );

      final book1Stats = controller.getBookStats('book1');
      final book2Stats = controller.getBookStats('book2');

      expect(book1Stats.totalSessions, equals(1));
      expect(book1Stats.totalWordsPresented, equals(1000));
      // Weighted average: 1000 words / 10 minutes = 100 WPM
      expect(book1Stats.averageWpm, closeTo(100, 0.1));

      expect(book2Stats.totalSessions, equals(1));
      expect(book2Stats.totalWordsPresented, equals(500));
      // Weighted average: 500 words / 5 minutes = 100 WPM
      expect(book2Stats.averageWpm, closeTo(100, 0.1));
    });

    test('returns zero stats when no sessions exist', () {
      final stats = controller.getOverallStats();

      expect(stats.totalSessions, equals(0));
      expect(stats.totalWordsPresented, equals(0));
      expect(stats.averageWpm, equals(0));
      expect(stats.totalReadingTimeMinutes, equals(0));
    });

    test('gets recent sessions in reverse chronological order', () async {
      final now = DateTime.now();

      // Add 3 sessions at different times
      await controller.recordSession(
        bookId: 'book1',
        startTime: now.subtract(const Duration(minutes: 30)),
        endTime: now.subtract(const Duration(minutes: 25)),
        wordsPresented: 500,
        averageWpm: 200,
      );

      await controller.recordSession(
        bookId: 'book1',
        startTime: now.subtract(const Duration(minutes: 20)),
        endTime: now.subtract(const Duration(minutes: 15)),
        wordsPresented: 750,
        averageWpm: 300,
      );

      await controller.recordSession(
        bookId: 'book1',
        startTime: now.subtract(const Duration(minutes: 10)),
        endTime: now.subtract(const Duration(minutes: 5)),
        wordsPresented: 1000,
        averageWpm: 400,
      );

      final recent = controller.getRecentSessions(limit: 2);

      expect(recent.length, equals(2));
      // Most recent should be first
      expect(recent[0].wordsPresented, equals(1000));
      expect(recent[1].wordsPresented, equals(750));
    });

    test('clears all sessions', () async {
      final now = DateTime.now();

      await controller.recordSession(
        bookId: 'book1',
        startTime: now.subtract(const Duration(minutes: 10)),
        endTime: now,
        wordsPresented: 1000,
        averageWpm: 300,
      );

      expect(controller.state.length, equals(1));

      controller.clearAll();

      expect(controller.state.length, equals(0));
      expect(controller.getOverallStats().totalSessions, equals(0));
    });

    test('handles session duration calculation correctly', () async {
      final startTime = DateTime(2024, 1, 1, 10, 0);
      final endTime = DateTime(2024, 1, 1, 10, 30); // 30 minutes later

      await controller.recordSession(
        bookId: 'book1',
        startTime: startTime,
        endTime: endTime,
        wordsPresented: 9000,
        averageWpm: 300,
      );

      final session = controller.state[0];
      expect(session.duration.inMinutes, equals(30));
    });
  });
}
