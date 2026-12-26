import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';

import 'package:rsvp_reader/core/storage/database.dart';
import 'package:rsvp_reader/features/library/application/library_controller.dart';

/// Test that verifies library persistence works correctly across database instances.
void main() {
  group('Library Persistence', () {
    test('Books persist when creating new database instance', () async {
      // Create first database instance and add a book
      final db1 = AppDatabase.forTesting();
      
      final bookId = await db1.insertBook(
        BooksCompanion.insert(
          title: 'Test Book 1',
          author: const Value('Author 1'),
          storageKey: 'test_key_1.epub',
        ),
      );
      
      // Verify it's in the first instance
      var books = await db1.getAllBooks();
      expect(books.length, equals(1));
      expect(books.first.title, equals('Test Book 1'));
      
      // Create a second database instance (simulating app restart)
      final db2 = AppDatabase.forTesting();
      
      // The book should still be there
      books = await db2.getAllBooks();
      expect(books.length, equals(1));
      expect(books.first.title, equals('Test Book 1'));
      expect(books.first.id, equals(bookId));
      
      await db1.closeDatabase();
      await db2.closeDatabase();
    });

    test('LibraryController loads books correctly', () async {
      final db = AppDatabase.forTesting();
      final controller = LibraryController(db);
      
      // Add a book directly to database
      await db.insertBook(
        BooksCompanion.insert(
          title: 'Test Book',
          author: const Value('Test Author'),
          storageKey: 'test_key.epub',
        ),
      );
      
      // Load books through controller
      await controller.loadBooks();
      
      expect(controller.state.books.length, equals(1));
      expect(controller.state.books.first.title, equals('Test Book'));
      expect(controller.state.books.first.author, equals('Test Author'));
      expect(controller.state.isLoading, isFalse);
      expect(controller.state.error, isNull);
      
      await db.closeDatabase();
    });

    test('Multiple books can be imported and persisted', () async {
      final db = AppDatabase.forTesting();
      
      // Import multiple books
      await db.insertBook(
        BooksCompanion.insert(
          title: 'Book 1',
          author: const Value('Author 1'),
          storageKey: 'key1.epub',
        ),
      );
      
      await db.insertBook(
        BooksCompanion.insert(
          title: 'Book 2',
          author: const Value('Author 2'),
          storageKey: 'key2.epub',
        ),
      );
      
      await db.insertBook(
        BooksCompanion.insert(
          title: 'Book 3',
          author: const Value('Author 3'),
          storageKey: 'key3.epub',
        ),
      );
      
      // Verify all books are there
      final books = await db.getAllBooks();
      expect(books.length, equals(3));
      
      // Create new instance and verify persistence
      final db2 = AppDatabase.forTesting();
      final books2 = await db2.getAllBooks();
      expect(books2.length, equals(3));
      
      await db.closeDatabase();
      await db2.closeDatabase();
    });

    test('Book with progress persists correctly', () async {
      final db = AppDatabase.forTesting();
      
      // Add a book
      final bookId = await db.insertBook(
        BooksCompanion.insert(
          title: 'Book with Progress',
          author: const Value('Author'),
          storageKey: 'key.epub',
        ),
      );
      
      // Add progress for the book
      await db.saveProgress(
        ReadingProgressCompanion.insert(
          bookId: bookId,
          chapterIndex: const Value(5),
          wordIndex: const Value(1000),
        ),
      );
      
      // Verify progress is saved
      final progress = await db.getProgress(bookId);
      expect(progress, isNotNull);
      expect(progress!.chapterIndex, equals(5));
      expect(progress.wordIndex, equals(1000));
      
      // Create new instance and verify
      final db2 = AppDatabase.forTesting();
      final progress2 = await db2.getProgress(bookId);
      expect(progress2, isNotNull);
      expect(progress2!.chapterIndex, equals(5));
      
      await db.closeDatabase();
      await db2.closeDatabase();
    });
  });
}
