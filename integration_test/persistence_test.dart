import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path_provider/path_provider.dart';

import 'package:rsvp_reader/core/storage/database.dart';
import 'package:rsvp_reader/core/platform/providers.dart';

/// Test that verifies library persistence works correctly.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  test('Database persists across app restarts', () async {
    // Get the documents directory
    final docsDir = await getApplicationDocumentsDirectory();
    final dbPath = '${docsDir.path}/db.sqlite';
    final epubsDir = '${docsDir.path}/epubs';

    // ignore: avoid_print
    // ignore: avoid_print
    print('\n=== PERSISTENCE TEST ===');
    // ignore: avoid_print
    // ignore: avoid_print
    print('Documents directory: ${docsDir.path}');
    // ignore: avoid_print
    // ignore: avoid_print
    print('Database path: $dbPath');
    // ignore: avoid_print
    // ignore: avoid_print
    print('EPUBs directory: $epubsDir');

    // Check if database file exists
    final dbFile = File(dbPath);
    // ignore: avoid_print
    // ignore: avoid_print
    print('Database file exists: ${dbFile.existsSync()}');

    // Check if EPUBs directory exists
    final epubsDirectory = Directory(epubsDir);
    // ignore: avoid_print
    // ignore: avoid_print
    print('EPUBs directory exists: ${epubsDirectory.existsSync()}');

    if (epubsDirectory.existsSync()) {
      final files = epubsDirectory.listSync();
    // ignore: avoid_print
    // ignore: avoid_print
      print('Files in EPUBs directory: ${files.length}');
      for (final file in files.take(5)) {
    // ignore: avoid_print
    // ignore: avoid_print
        print('  - ${file.path}');
      }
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
        print('  - ID: ${book.id}, Title: ${book.title}, StorageKey: ${book.storageKey}');
        
        // Verify the EPUB file exists
        final epubFile = File('$epubsDir/${book.storageKey}');
    // ignore: avoid_print
    // ignore: avoid_print
        print('    EPUB file exists: ${epubFile.existsSync()}');
        
        if (epubFile.existsSync()) {
          final size = await epubFile.length();
    // ignore: avoid_print
    // ignore: avoid_print
          print('    EPUB file size: $size bytes');
        }
      }
      
      expect(books, isNotEmpty, reason: 'Database should have books after import');
    } finally {
      await db.closeDatabase();
    }

    // ignore: avoid_print
    // ignore: avoid_print
    print('\n=== TEST PASSED ===');
  });

  test('Can save and retrieve a book', () async {
    final docsDir = await getApplicationDocumentsDirectory();
    final epubsDir = '${docsDir.path}/epubs';
    
    // Create storage directory if it doesn't exist
    final epubsDirectory = Directory(epubsDir);
    if (!epubsDirectory.existsSync()) {
      epubsDirectory.createSync(recursive: true);
    }

    final db = AppDatabase();
    final storage = FileSystemDocumentStorage();

    try {
      // Create a test EPUB file (simple bytes)
      final testBytes = Uint8List.fromList([1, 2, 3, 4, 5]);
      final testFilename = 'test_book.epub';
      
      // Save it
    // ignore: avoid_print
    // ignore: avoid_print
      print('\n=== SAVE TEST ===');
      final storageKey = await storage.saveDocument(testBytes, testFilename);
    // ignore: avoid_print
    // ignore: avoid_print
      print('Saved with storage key: $storageKey');
      
      // Insert into database
      final bookId = await db.insertBook(
        BooksCompanion.insert(
          title: 'Test Book',
          author: const Value('Test Author'),
          storageKey: storageKey,
        ),
      );
    // ignore: avoid_print
    // ignore: avoid_print
      print('Inserted book with ID: $bookId');
      
      // Retrieve it
      final retrievedBytes = await storage.loadDocument(storageKey);
    // ignore: avoid_print
    // ignore: avoid_print
      print('Retrieved bytes length: ${retrievedBytes?.length}');
      
      expect(retrievedBytes, isNotNull);
      expect(retrievedBytes!.length, equals(5));
      
      // Verify it's in the database
      final books = await db.getAllBooks();
      final testBook = books.firstWhere((b) => b.id == bookId);
      expect(testBook.title, equals('Test Book'));
      expect(testBook.storageKey, equals(storageKey));
      
    // ignore: avoid_print
    // ignore: avoid_print
      print('=== SAVE TEST PASSED ===');
      
      // Clean up
      await storage.deleteDocument(storageKey);
      await (db.delete(db.books)..where((t) => t.id.equals(bookId))).go();
      
    } finally {
      await db.closeDatabase();
    }
  });
}
