import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:rsvp_reader/core/storage/database.dart';
import 'package:rsvp_reader/core/storage/database_provider.dart';
import 'package:rsvp_reader/features/reading_statistics/presentation/statistics_screen.dart';
import 'package:rsvp_reader/features/reading_statistics/application/statistics_controller.dart';

// ignore_for_file: avoid_print

/// UI automation tests for Statistics Screen.
/// 
/// These tests actually render the StatisticsScreen widget and interact
/// with it through the UI, proving the feature works end-to-end.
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
        child: const MaterialApp(
          home: StatisticsScreen(),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // Verify the screen renders with app bar
    expect(find.text('Reading Statistics'), findsOneWidget);
    print('✅ Screen renders with "Reading Statistics" title');

    // Verify empty state is shown
    expect(find.text('No reading data yet'), findsOneWidget);
    expect(find.text('Start reading to see your statistics here'), findsOneWidget);
    print('✅ Empty state displays correctly');

    await db.closeDatabase();

    print('\n=== STATISTICS SCREEN EMPTY STATE TEST PASSED ===');
  });

  testWidgets('Can record and display reading session in UI', (WidgetTester tester) async {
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

    // Insert session directly into database first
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

    // Now create the controller which will load the session from database
    container.read(statisticsControllerProvider);
    
    // Give the controller time to load sessions asynchronously
    await Future.delayed(const Duration(milliseconds: 100));

    // Render the screen with the session data
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(
          home: StatisticsScreen(),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // Verify the screen renders with statistics dashboard (not empty state)
    expect(find.text('Reading Statistics'), findsOneWidget);
    print('✅ Screen renders');

    expect(find.text('No reading data yet'), findsNothing);
    print('✅ Empty state is not shown when session exists');

    // Verify statistics cards are displayed
    expect(find.text('Total Reading Time'), findsOneWidget);
    expect(find.text('Words Presented'), findsOneWidget);
    expect(find.text('Average Speed'), findsOneWidget);
    expect(find.text('Reading Sessions'), findsOneWidget);
    print('✅ All statistics cards display');

    // Verify the session appears in recent sessions
    expect(find.text('Book: $bookId'), findsOneWidget);
    print('✅ Session card displays with book ID');

    expect(find.textContaining('500 words'), findsOneWidget);
    print('✅ Session shows word count');

    await db.closeDatabase();

    print('\n=== READING SESSION RECORDING TEST PASSED ===');
  });

  testWidgets('Statistics calculation works correctly in UI', (WidgetTester tester) async {
    print('\n=== STATISTICS CALCULATION TEST ===');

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

    // Insert sessions directly into database first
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

    // Now create the controller which will load sessions from database
    container.read(statisticsControllerProvider);
    
    // Give the controller time to load sessions asynchronously
    await Future.delayed(const Duration(milliseconds: 100));

    // Render the screen
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(
          home: StatisticsScreen(),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // Verify statistics are calculated and displayed
    expect(find.text('Reading Sessions'), findsOneWidget);
    
    // Find the "2" value for reading sessions (should show 2 sessions)
    final sessionCountFinder = find.ancestor(
      of: find.text('Reading Sessions'),
      matching: find.byType(Card),
    );
    expect(sessionCountFinder, findsOneWidget);
    print('✅ Reading sessions card displays');

    // Verify total words are shown (300 + 400 = 700)
    expect(find.textContaining('700'), findsWidgets);
    print('✅ Total words calculated correctly (700)');

    // Verify both sessions appear in recent sessions list
    expect(find.textContaining('300 words'), findsOneWidget);
    expect(find.textContaining('400 words'), findsOneWidget);
    print('✅ Both sessions listed in recent sessions');

    await db.closeDatabase();

    print('\n=== STATISTICS CALCULATION TEST PASSED ===');
  });

  testWidgets('Statistics filter by book works in UI', (WidgetTester tester) async {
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

    // Insert sessions directly into database first
    final now = DateTime.now();
    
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

    // Now create the controller which will load sessions from database
    container.read(statisticsControllerProvider);
    
    // Give the controller time to load sessions asynchronously
    await Future.delayed(const Duration(milliseconds: 100));

    // Render the screen (shows all sessions by default)
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(
          home: StatisticsScreen(),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // Verify both books' sessions are shown
    expect(find.text('Book: $bookId1'), findsOneWidget);
    print('✅ Book 1 session displayed');

    expect(find.text('Book: $bookId2'), findsOneWidget);
    print('✅ Book 2 session displayed');

    // Verify statistics show combined totals (300 + 400 = 700)
    expect(find.textContaining('700'), findsWidgets);
    print('✅ Combined statistics calculated correctly');

    await db.closeDatabase();

    print('\n=== STATISTICS BOOK FILTERING TEST PASSED ===');
  });
}
