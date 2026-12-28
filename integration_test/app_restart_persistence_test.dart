import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path_provider/path_provider.dart';

import 'package:monoword/core/storage/database.dart';

/// Test that reproduces the user's reported issue:
/// 1. Import a book
/// 2. Close and reopen the app
/// 3. Verify the book is still there
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  test('Books persist after app restart', () async {
    // Get the actual app data directory
    final docsDir = await getApplicationDocumentsDirectory();
    final dbPath = '${docsDir.path}/db.sqlite';
    final epubsDir = Directory('${docsDir.path}/epubs');

    if (!epubsDir.existsSync()) {
      epubsDir.createSync(recursive: true);
    }

    // ignore: avoid_print
    print('\n=== APP RESTART PERSISTENCE TEST ===');
    // ignore: avoid_print
    print('App data directory: ${docsDir.path}');
    // ignore: avoid_print
    print('Database path: $dbPath');
    // ignore: avoid_print
    print('EPUBs directory: ${epubsDir.path}');

    // Step 1: Insert a book
    final db = AppDatabase();
    int testBookId;
    
    try {
      // Create a test EPUB file
      final storageKey = 'persistence_test_${DateTime.now().millisecondsSinceEpoch}.epub';
      final epubFile = File('${epubsDir.path}/$storageKey');
      await epubFile.writeAsString('Test content for persistence');

      // Insert book
      testBookId = await db.insertBook(
        BooksCompanion.insert(
          title: 'Persistence Test Book',
          author: const Value('Test Author'),
          storageKey: storageKey,
        ),
      );
      // ignore: avoid_print
      print('\nInserted book with ID: $testBookId');
    } finally {
      await db.closeDatabase();
    }

    // Step 2: Reopen database (simulating app restart)
    final db2 = AppDatabase();
    
    try {
      final books = await db2.getAllBooks();
      // ignore: avoid_print
      print('\nBooks in database after restart: ${books.length}');

      for (final book in books) {
        // ignore: avoid_print
        print('  - ID: ${book.id}, Title: ${book.title}');
      }

      // Verify our test book is still there
      final testBook = books.where((b) => b.id == testBookId).toList();
      
      if (testBook.isEmpty) {
        // ignore: avoid_print
        print('\n❌ FAILURE: Test book not found after restart!');
        fail('Book should persist across app restarts, but it was not found');
      } else {
        // ignore: avoid_print
        print('\n✅ SUCCESS: Book persisted correctly!');
        expect(testBook.first.title, equals('Persistence Test Book'));
      }

    } finally {
      await db2.closeDatabase();
    }
  });

  test('Can manually insert and verify book persists', () async {
    final docsDir = await getApplicationDocumentsDirectory();
    final epubsDir = Directory('${docsDir.path}/epubs');

    if (!epubsDir.existsSync()) {
      epubsDir.createSync(recursive: true);
    }

    final db = AppDatabase();

    try {
      // Create a test EPUB file
      final testContent = 'Test EPUB content for persistence verification';
      final storageKey = 'persistence_test_${DateTime.now().millisecondsSinceEpoch}.epub';
      final epubFile = File('${epubsDir.path}/$storageKey');

      await epubFile.writeAsString(testContent);
    // ignore: avoid_print
    // ignore: avoid_print
      print('\nCreated test EPUB file: ${epubFile.path}');
    // ignore: avoid_print
    // ignore: avoid_print
      print('File exists: ${epubFile.existsSync()}');

      // Insert into database
      final bookId = await db.insertBook(
        BooksCompanion.insert(
          title: 'Persistence Test Book',
          author: const Value('Test Author'),
          storageKey: storageKey,
        ),
      );
    // ignore: avoid_print
    // ignore: avoid_print
      print('Inserted book with ID: $bookId');

      // Verify it's in the database
      final books = await db.getAllBooks();
    // ignore: avoid_print
    // ignore: avoid_print
      print('\nBooks after insert: ${books.length}');

      final testBook = books.firstWhere((b) => b.id == bookId);
      expect(testBook.title, equals('Persistence Test Book'));
      expect(testBook.storageKey, equals(storageKey));

      // Verify the EPUB file exists
      expect(epubFile.existsSync(), isTrue);

    // ignore: avoid_print
    // ignore: avoid_print
      print('\n✅ Manual insert and verification passed');

      // Clean up
      await epubFile.delete();
      await (db.delete(db.books)..where((t) => t.id.equals(bookId))).go();

    } finally {
      await db.closeDatabase();
    }
  });
}
