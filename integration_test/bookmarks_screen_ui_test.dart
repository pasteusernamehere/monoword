import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:rsvp_reader/core/storage/database.dart';
import 'package:rsvp_reader/core/storage/database_provider.dart';
import 'package:rsvp_reader/features/bookmarks/presentation/bookmarks_list_screen.dart';
import 'package:rsvp_reader/features/bookmarks/application/bookmark_controller.dart';

// ignore_for_file: avoid_print

/// UI automation tests for Bookmarks List Screen.
/// 
/// These tests actually render the BookmarksListScreen widget and interact
/// with it through the UI, proving the feature works end-to-end.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Bookmarks screen shows empty state when no bookmarks', (WidgetTester tester) async {
    print('\n=== BOOKMARKS SCREEN EMPTY STATE TEST ===');

    final db = AppDatabase.forTesting();
    
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
        ],
        child: MaterialApp(
          home: BookmarksListScreen(bookId: '1'),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // Verify the screen renders with app bar
    expect(find.text('Bookmarks'), findsOneWidget);
    print('✅ Screen renders with "Bookmarks" title');

    // Verify empty state is shown
    expect(find.text('No bookmarks yet'), findsOneWidget);
    expect(find.text('Bookmark positions while reading to save them here'), findsOneWidget);
    print('✅ Empty state displays correctly');

    await db.closeDatabase();

    print('\n=== BOOKMARKS SCREEN EMPTY STATE TEST PASSED ===');
  });

  testWidgets('Can create and display bookmark in UI', (WidgetTester tester) async {
    print('\n=== BOOKMARK CREATION AND DISPLAY TEST ===');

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

    // Create a bookmark through the controller
    final controller = container.read(bookmarkControllerProvider.notifier);
    await controller.addBookmark(
      bookId: bookId,
      chapterIndex: 1,
      wordIndex: 100,
      description: 'Important passage',
    );

    // Render the screen with the bookmark
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          home: BookmarksListScreen(bookId: bookId.toString()),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // Verify the bookmark appears in the UI
    expect(find.text('Bookmarks'), findsOneWidget);
    print('✅ Screen renders');

    // Verify bookmark card is displayed with correct information
    expect(find.text('Chapter 2, Word 100'), findsOneWidget);
    print('✅ Bookmark displays "Chapter 2, Word 100"');

    expect(find.text('Important passage'), findsOneWidget);
    print('✅ Bookmark description displays');

    // Verify empty state is NOT shown
    expect(find.text('No bookmarks yet'), findsNothing);
    print('✅ Empty state is not shown when bookmark exists');

    await db.closeDatabase();

    print('\n=== BOOKMARK CREATION AND DISPLAY TEST PASSED ===');
  });

  testWidgets('Can delete bookmark from UI', (WidgetTester tester) async {
    print('\n=== BOOKMARK DELETION TEST ===');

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

    // Create a bookmark through the controller
    final controller = container.read(bookmarkControllerProvider.notifier);
    await controller.addBookmark(
      bookId: bookId,
      chapterIndex: 0,
      wordIndex: 50,
      description: 'To be deleted',
    );

    // Render the screen with the bookmark
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          home: BookmarksListScreen(bookId: bookId.toString()),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // Verify bookmark is displayed
    expect(find.text('Chapter 1, Word 50'), findsOneWidget);
    print('✅ Bookmark initially displayed');

    // Tap the delete button
    final deleteButton = find.byIcon(Icons.delete_outline);
    expect(deleteButton, findsOneWidget);
    await tester.tap(deleteButton);
    await tester.pumpAndSettle();

    // Verify bookmark is removed and empty state appears
    expect(find.text('Chapter 1, Word 50'), findsNothing);
    print('✅ Bookmark removed from UI');

    expect(find.text('No bookmarks yet'), findsOneWidget);
    print('✅ Empty state shown after deletion');

    await db.closeDatabase();

    print('\n=== BOOKMARK DELETION TEST PASSED ===');
  });

  testWidgets('Bookmarks are filtered by book ID in UI', (WidgetTester tester) async {
    print('\n=== BOOKMARK FILTERING TEST ===');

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

    final controller = container.read(bookmarkControllerProvider.notifier);

    // Create bookmarks for both books
    await controller.addBookmark(
      bookId: bookId1,
      chapterIndex: 0,
      wordIndex: 10,
      description: 'Book 1 bookmark',
    );
    
    await controller.addBookmark(
      bookId: bookId2,
      chapterIndex: 1,
      wordIndex: 20,
      description: 'Book 2 bookmark',
    );

    // Render screen for Book 1 only
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          home: BookmarksListScreen(bookId: bookId1.toString()),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // Verify only Book 1's bookmark is shown
    expect(find.text('Chapter 1, Word 10'), findsOneWidget);
    print('✅ Book 1 bookmark displayed');

    expect(find.text('Book 1 bookmark'), findsOneWidget);
    print('✅ Book 1 description shown');

    expect(find.text('Chapter 2, Word 20'), findsNothing);
    print('✅ Book 2 bookmark NOT shown (correctly filtered)');

    await db.closeDatabase();

    print('\n=== BOOKMARK FILTERING TEST PASSED ===');
  });
}
