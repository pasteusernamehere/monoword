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

    print('\n=== PERSISTENCE TEST ===');
    print('Documents directory: ${docsDir.path}');
    print('Database path: $dbPath');
    print('EPUBs directory: $epubsDir');

    // Check if database file exists
    final dbFile = File(dbPath);
    print('Database file exists: ${dbFile.existsSync()}');

    // Check if EPUBs directory exists
    final epubsDirectory = Directory(epubsDir);
    print('EPUBs directory exists: ${epubsDirectory.existsSync()}');

    if (epubsDirectory.existsSync()) {
      final files = epubsDirectory.listSync();
      print('Files in EPUBs directory: ${files.length}');
      for (final file in files.take(5)) {
        print('  - ${file.path}');
      }
    }

    // Open database and check contents
    final db = AppDatabase();
    
    try {
      final books = await db.getAllBooks();
      print('\nBooks in database: ${books.length}');
      
      for (final book in books) {
        print('  - ID: ${book.id}, Title: ${book.title}, StorageKey: ${book.storageKey}');
        
        // Verify the EPUB file exists
        final epubFile = File('$epubsDir/${book.storageKey}');
        print('    EPUB file exists: ${epubFile.existsSync()}');
        
        if (epubFile.existsSync()) {
          final size = await epubFile.length();
          print('    EPUB file size: $size bytes');
        }
      }
      
      expect(books, isNotEmpty, reason: 'Database should have books after import');
    } finally {
      await db.closeDatabase();
    }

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
      print('\n=== SAVE TEST ===');
      final storageKey = await storage.saveDocument(testBytes, testFilename);
      print('Saved with storage key: $storageKey');
      
      // Insert into database
      final bookId = await db.insertBook(
        BooksCompanion.insert(
          title: 'Test Book',
          author: const Value('Test Author'),
          storageKey: storageKey,
        ),
      );
      print('Inserted book with ID: $bookId');
      
      // Retrieve it
      final retrievedBytes = await storage.loadDocument(storageKey);
      print('Retrieved bytes length: ${retrievedBytes?.length}');
      
      expect(retrievedBytes, isNotNull);
      expect(retrievedBytes!.length, equals(5));
      
      // Verify it's in the database
      final books = await db.getAllBooks();
      final testBook = books.firstWhere((b) => b.id == bookId);
      expect(testBook.title, equals('Test Book'));
      expect(testBook.storageKey, equals(storageKey));
      
      print('=== SAVE TEST PASSED ===');
      
      // Clean up
      await storage.deleteDocument(storageKey);
      await (db.delete(db.books)..where((t) => t.id.equals(bookId))).go();
      
    } finally {
      await db.closeDatabase();
    }
  });
}
