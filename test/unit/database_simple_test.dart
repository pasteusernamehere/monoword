import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';

import 'package:rsvp_reader/core/storage/database.dart';

/// Simple test to verify database operations work.
void main() {
  test('Database can insert and retrieve books', () async {
    final db = AppDatabase.forTesting();
    
    try {
      // Insert a book
      final bookId = await db.insertBook(
        BooksCompanion.insert(
          title: 'Test Book',
          author: const Value('Test Author'),
          storageKey: 'test_key.epub',
        ),
      );
      
      expect(bookId, greaterThan(0));
      
      // Retrieve all books
      final books = await db.getAllBooks();
      expect(books.length, equals(1));
      expect(books.first.title, equals('Test Book'));
      
      // Retrieve specific book
      final book = await db.getBook(bookId);
      expect(book, isNotNull);
      expect(book!.title, equals('Test Book'));
      
    } finally {
      await db.closeDatabase();
    }
  });

  test('Database operations do not throw exceptions', () async {
    final db = AppDatabase.forTesting();
    
    try {
      // These operations should not throw
      await db.getAllBooks();
      await db.getBook(1);
      await db.getProgress(1);
      
    } finally {
      await db.closeDatabase();
    }
  });
}
