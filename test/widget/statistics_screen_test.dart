import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:monoword/core/storage/database.dart';
import 'package:monoword/core/storage/database_provider.dart';
import 'package:monoword/features/reading_statistics/presentation/statistics_screen.dart';

void main() {
  group('StatisticsScreen', () {
    late AppDatabase database;
    late ProviderContainer container;

    setUp(() async {
      database = AppDatabase.forTesting();
      container = ProviderContainer(
        overrides: [
          databaseProvider.overrideWithValue(database),
        ],
      );
    });

    tearDown(() async {
      container.dispose();
      await database.close();
    });

    testWidgets('shows empty state when no reading data', (WidgetTester tester) async {
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: StatisticsScreen(),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Verify empty state is shown
      expect(find.text('No reading data yet'), findsOneWidget);
      expect(find.text('Start reading to see your statistics here'), findsOneWidget);
      expect(find.byIcon(Icons.bar_chart), findsOneWidget);
    });

    testWidgets('shows statistics dashboard when data exists', (WidgetTester tester) async {
      // Insert a book first
      final bookId = await database.insertBook(
        BooksCompanion.insert(
          title: 'Test Book',
          storageKey: 'test_key',
        ),
      );

      // Insert a reading session
      await database.recordSession(
        ReadingSessionsCompanion.insert(
          bookId: bookId,
          startTime: DateTime.now().subtract(const Duration(hours: 1)),
          endTime: DateTime.now(),
          wordsPresented: 1000,
          averageWpm: 250.0,
        ),
      );

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: StatisticsScreen(),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Verify dashboard is shown (not empty state)
      expect(find.text('No reading data yet'), findsNothing);
      expect(find.text('Reading Statistics'), findsOneWidget);
      
      // Should show some statistics content
      expect(find.text('Words Presented'), findsOneWidget);
      expect(find.text('Average Speed'), findsOneWidget);
      expect(find.text('Total Reading Time'), findsOneWidget);
    });

    testWidgets('displays correct total words read', (WidgetTester tester) async {
      // Insert a book
      final bookId = await database.insertBook(
        BooksCompanion.insert(
          title: 'Test Book',
          storageKey: 'test_key',
        ),
      );

      // Insert multiple reading sessions
      await database.recordSession(
        ReadingSessionsCompanion.insert(
          bookId: bookId,
          startTime: DateTime.now().subtract(const Duration(hours: 2)),
          endTime: DateTime.now().subtract(const Duration(hours: 1)),
          wordsPresented: 500,
          averageWpm: 200.0,
        ),
      );

      await database.recordSession(
        ReadingSessionsCompanion.insert(
          bookId: bookId,
          startTime: DateTime.now().subtract(const Duration(hours: 1)),
          endTime: DateTime.now(),
          wordsPresented: 750,
          averageWpm: 300.0,
        ),
      );

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: StatisticsScreen(),
          ),
        ),
      );

      // Wait for async data loading to complete
      await tester.pumpAndSettle(const Duration(milliseconds: 100));

      // Verify total words (500 + 750 = 1250) - formatted as "1.3K" by _formatNumber
      expect(find.text('Words Presented'), findsOneWidget);
      expect(find.textContaining('1.3K'), findsWidgets);
    });

    testWidgets('shows app bar with correct title', (WidgetTester tester) async {
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: StatisticsScreen(),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Reading Statistics'), findsOneWidget);
      expect(find.byType(AppBar), findsOneWidget);
    });

    testWidgets('handles multiple books with sessions', (WidgetTester tester) async {
      // Insert first book
      final bookId1 = await database.insertBook(
        BooksCompanion.insert(
          title: 'Book One',
          storageKey: 'key1',
        ),
      );

      // Insert second book
      final bookId2 = await database.insertBook(
        BooksCompanion.insert(
          title: 'Book Two',
          storageKey: 'key2',
        ),
      );

      // Add sessions to both books
      await database.recordSession(
        ReadingSessionsCompanion.insert(
          bookId: bookId1,
          startTime: DateTime.now().subtract(const Duration(hours: 3)),
          endTime: DateTime.now().subtract(const Duration(hours: 2)),
          wordsPresented: 1000,
          averageWpm: 250.0,
        ),
      );

      await database.recordSession(
        ReadingSessionsCompanion.insert(
          bookId: bookId2,
          startTime: DateTime.now().subtract(const Duration(hours: 1)),
          endTime: DateTime.now(),
          wordsPresented: 500,
          averageWpm: 300.0,
        ),
      );

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: StatisticsScreen(),
          ),
        ),
      );

      // Wait for async data loading to complete
      await tester.pumpAndSettle(const Duration(milliseconds: 100));

      // Verify combined total (1000 + 500 = 1500) - formatted as "1.5K" by _formatNumber
      expect(find.text('Words Presented'), findsOneWidget);
      expect(find.textContaining('1.5K'), findsWidgets);
    });
  });
}
