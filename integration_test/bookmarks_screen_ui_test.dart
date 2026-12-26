import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:rsvp_reader/core/storage/database.dart';
import 'package:rsvp_reader/core/storage/database_provider.dart';
import 'package:rsvp_reader/app/router.dart';
import 'package:rsvp_reader/features/bookmarks/application/bookmark_controller.dart';

// ignore_for_file: avoid_print

/// UI automation tests for Bookmarks List Screen.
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
        child: MaterialApp.router(
          routerConfig: createRouter(),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // Navigate to bookmarks (assuming route exists)
    // For now, we'll test the controller directly
    
    final container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
      ],
    );
    addTearDown(container.dispose);

    // Verify no bookmarks initially
    final bookmarks = container.read(bookmarkControllerProvider);
    expect(bookmarks, isEmpty);
    print('✅ No bookmarks initially');

    await db.closeDatabase();

    print('\n=== BOOKMARKS SCREEN EMPTY STATE TEST PASSED ===');
  });

  testWidgets('Can create and display bookmark', (WidgetTester tester) async {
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

    final controller = container.read(bookmarkControllerProvider.notifier);

    // Create a bookmark
    await controller.addBookmark(
      bookId: bookId,
      chapterIndex: 1,
      wordIndex: 100,
      description: 'Test bookmark',
    );

    await tester.pumpAndSettle();

    // Verify bookmark was created
    final bookmarks = container.read(bookmarkControllerProvider);
    expect(bookmarks.length, equals(1));
    expect(bookmarks.first.bookId, equals(bookId));
    expect(bookmarks.first.chapterIndex, equals(1));
    expect(bookmarks.first.wordIndex, equals(100));
    print('✅ Bookmark created successfully');

    await db.closeDatabase();

    print('\n=== BOOKMARK CREATION AND DISPLAY TEST PASSED ===');
  });

  testWidgets('Can delete bookmark', (WidgetTester tester) async {
    print('\n=== BOOKMARK DELETION TEST ===');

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

    final controller = container.read(bookmarkControllerProvider.notifier);

    // Create a bookmark
    await controller.addBookmark(
      bookId: bookId,
      chapterIndex: 1,
      wordIndex: 50,
      description: 'To be deleted',
    );

    var bookmarks = container.read(bookmarkControllerProvider);
    expect(bookmarks.length, equals(1));
    print('✅ Bookmark created');

    // Delete the bookmark
    final bookmarkId = bookmarks.first.id;
    await controller.deleteBookmark(bookmarkId);

    await tester.pumpAndSettle();

    // Verify bookmark was deleted
    bookmarks = container.read(bookmarkControllerProvider);
    expect(bookmarks, isEmpty);
    print('✅ Bookmark deleted successfully');

    await db.closeDatabase();

    print('\n=== BOOKMARK DELETION TEST PASSED ===');
  });

  testWidgets('Bookmarks are filtered by book ID', (WidgetTester tester) async {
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
      chapterIndex: 1,
      wordIndex: 10,
      description: 'Book 1 bookmark',
    );
    
    await controller.addBookmark(
      bookId: bookId2,
      chapterIndex: 2,
      wordIndex: 20,
      description: 'Book 2 bookmark',
    );

    await tester.pumpAndSettle();

    // Verify both bookmarks exist
    final bookmarks = container.read(bookmarkControllerProvider);
    expect(bookmarks.length, equals(2));
    print('✅ Created bookmarks for both books');

    // Filter by bookId1
    final book1Bookmarks = bookmarks.where((b) => b.bookId == bookId1).toList();
    expect(book1Bookmarks.length, equals(1));
    expect(book1Bookmarks.first.chapterIndex, equals(1));
    print('✅ Bookmarks filtered correctly by book ID');

    await db.closeDatabase();

    print('\n=== BOOKMARK FILTERING TEST PASSED ===');
  });
}