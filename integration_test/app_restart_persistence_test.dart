import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path_provider/path_provider.dart';

import 'package:rsvp_reader/core/storage/database.dart';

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

    // ignore: avoid_print
    // ignore: avoid_print
    print('\n=== APP RESTART PERSISTENCE TEST ===');
    // ignore: avoid_print
    // ignore: avoid_print
    print('App data directory: ${docsDir.path}');
    // ignore: avoid_print
    // ignore: avoid_print
    print('Database path: $dbPath');
    // ignore: avoid_print
    // ignore: avoid_print
    print('EPUBs directory: ${epubsDir.path}');

    // Check initial state
    final dbFile = File(dbPath);
    // ignore: avoid_print
    // ignore: avoid_print
    print('\nInitial state:');
    // ignore: avoid_print
    // ignore: avoid_print
    print('  Database file exists: ${dbFile.existsSync()}');
    // ignore: avoid_print
    // ignore: avoid_print
    print('  EPUBs directory exists: ${epubsDir.existsSync()}');

    if (epubsDir.existsSync()) {
      final files = epubsDir.listSync();
    // ignore: avoid_print
    // ignore: avoid_print
      print('  Files in EPUBs: ${files.length}');
    }

    // Open database and check contents
    final db = AppDatabase();

    try {
      final books = await db.getAllBooks();
    // ignore: avoid_print
    // ignore: avoid_print
      print('\nBooks in database: ${books.length}');

      for (final book in books) {
    // ignore: avoid_print
    // ignore: avoid_print
        print('  - ID: ${book.id}, Title: ${book.title}');
    // ignore: avoid_print
    // ignore: avoid_print
        print('    StorageKey: ${book.storageKey}');

        // Check if EPUB file exists
        final epubFile = File('${epubsDir.path}/${book.storageKey}');
    // ignore: avoid_print
    // ignore: avoid_print
        print('    EPUB file exists: ${epubFile.existsSync()}');
      }

      // If no books exist, this is the problem - they should persist
      if (books.isEmpty) {
    // ignore: avoid_print
    // ignore: avoid_print
        print('\n❌ FAILURE: No books in database!');
    // ignore: avoid_print
    // ignore: avoid_print
        print('This confirms the user\'s report that books don\'t persist.');
        fail('Books should persist across app restarts, but database is empty');
      } else {
    // ignore: avoid_print
    // ignore: avoid_print
        print('\n✅ SUCCESS: Books persisted correctly!');
      }

    } finally {
      await db.closeDatabase();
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
