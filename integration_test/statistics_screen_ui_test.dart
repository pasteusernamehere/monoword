import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:rsvp_reader/core/storage/database.dart';
import 'package:rsvp_reader/core/storage/database_provider.dart';
import 'package:rsvp_reader/app/router.dart';
import 'package:rsvp_reader/features/reading_statistics/application/statistics_controller.dart';

// ignore_for_file: avoid_print

/// UI automation tests for Statistics Screen.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Statistics screen shows empty state when no sessions', (WidgetTester tester) async {
    print('\n=== STATISTICS SCREEN EMPTY STATE TEST ===');

    final db = AppDatabase.forTesting();
    
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
        ],
        child: MaterialApp.router(
          routerConfig: createRouter(),
        ),
      ),
    );

    await tester.pumpAndSettle();

    final container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
      ],
    );
    addTearDown(container.dispose);

    // Verify no sessions initially
    final sessions = container.read(statisticsControllerProvider);
    expect(sessions, isEmpty);
    print('✅ No reading sessions initially');

    await db.closeDatabase();

    print('\n=== STATISTICS SCREEN EMPTY STATE TEST PASSED ===');
  });

  testWidgets('Can record and display reading session', (WidgetTester tester) async {
    print('\n=== READING SESSION RECORDING TEST ===');

    final db = AppDatabase.forTesting();
    
    // Insert a test book
    final bookId = await db.insertBook(
      BooksCompanion.insert(
        title: 'Test Book',
        storageKey: 'test.epub',
      ),
    );

    final container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
      ],
    );
    addTearDown(container.dispose);

    // Record a reading session
    final startTime = DateTime.now().subtract(const Duration(minutes: 10));
    final endTime = DateTime.now();
    
    await db.recordSession(
      ReadingSessionsCompanion.insert(
        bookId: bookId,
        startTime: startTime,
        endTime: endTime,
        wordsPresented: 500,
        averageWpm: 250.0,
      ),
    );

    // Note: Sessions are loaded automatically in the controller constructor
    await tester.pumpAndSettle();

    // Verify session was recorded
    final sessions = container.read(statisticsControllerProvider);
    expect(sessions.length, equals(1));
    expect(sessions.first.bookId, equals(bookId));
    expect(sessions.first.wordsPresented, equals(500));
    print('✅ Reading session recorded successfully');

    await db.closeDatabase();

    print('\n=== READING SESSION RECORDING TEST PASSED ===');
  });

  testWidgets('Statistics calculation works correctly', (WidgetTester tester) async {
    print('\n=== STATISTICS CALCULATION TEST ===');

    final db = AppDatabase.forTesting();
    
    final bookId = await db.insertBook(
      BooksCompanion.insert(
        title: 'Test Book',
        storageKey: 'test.epub',
      ),
    );

    final container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
      ],
    );
    addTearDown(container.dispose);

    // Record multiple sessions
    final now = DateTime.now();
    
    await db.recordSession(
      ReadingSessionsCompanion.insert(
        bookId: bookId,
        startTime: now.subtract(const Duration(minutes: 20)),
        endTime: now.subtract(const Duration(minutes: 10)),
        wordsPresented: 300,
        averageWpm: 200.0,
      ),
    );
    
    await db.recordSession(
      ReadingSessionsCompanion.insert(
        bookId: bookId,
        startTime: now.subtract(const Duration(minutes: 10)),
        endTime: now,
        wordsPresented: 400,
        averageWpm: 250.0,
      ),
    );

    // Note: Sessions are loaded automatically in the controller constructor
    await tester.pumpAndSettle();

    final controller = container.read(statisticsControllerProvider.notifier);
    final stats = controller.getOverallStats();

    // Verify statistics
    expect(stats.totalWordsPresented, equals(700));
    expect(stats.totalSessions, equals(2));
    expect(stats.averageWpm, greaterThan(0));
    print('✅ Statistics calculated correctly');
    print('   Total words: ${stats.totalWordsPresented}');
    print('   Total sessions: ${stats.totalSessions}');
    print('   Average WPM: ${stats.averageWpm.toStringAsFixed(1)}');

    await db.closeDatabase();

    print('\n=== STATISTICS CALCULATION TEST PASSED ===');
  });

  testWidgets('Statistics filter by book works', (WidgetTester tester) async {
    print('\n=== STATISTICS BOOK FILTERING TEST ===');

    final db = AppDatabase.forTesting();
    
    // Insert two books
    final bookId1 = await db.insertBook(
      BooksCompanion.insert(
        title: 'Book 1',
        storageKey: 'book1.epub',
      ),
    );
    
    final bookId2 = await db.insertBook(
      BooksCompanion.insert(
        title: 'Book 2',
        storageKey: 'book2.epub',
      ),
    );

    final container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
      ],
    );
    addTearDown(container.dispose);

    final now = DateTime.now();
    
    // Record sessions for both books
    await db.recordSession(
      ReadingSessionsCompanion.insert(
        bookId: bookId1,
        startTime: now.subtract(const Duration(minutes: 20)),
        endTime: now.subtract(const Duration(minutes: 10)),
        wordsPresented: 300,
        averageWpm: 200.0,
      ),
    );
    
    await db.recordSession(
      ReadingSessionsCompanion.insert(
        bookId: bookId2,
        startTime: now.subtract(const Duration(minutes: 10)),
        endTime: now,
        wordsPresented: 400,
        averageWpm: 250.0,
      ),
    );

    // Note: Sessions are loaded automatically in the controller constructor
    await tester.pumpAndSettle();

    final controller = container.read(statisticsControllerProvider.notifier);
    
    // Get stats for book 1 only
    final book1Stats = controller.getBookStats(bookId1.toString());
    expect(book1Stats.totalWordsPresented, equals(300));
    print('✅ Book 1 statistics filtered correctly');

    // Get stats for book 2 only
    final book2Stats = controller.getBookStats(bookId2.toString());
    expect(book2Stats.totalWordsPresented, equals(400));
    print('✅ Book 2 statistics filtered correctly');

    await db.closeDatabase();

    print('\n=== STATISTICS BOOK FILTERING TEST PASSED ===');
  });
}