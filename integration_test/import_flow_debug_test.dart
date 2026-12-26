import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path_provider/path_provider.dart';

import 'package:rsvp_reader/core/storage/database.dart';
import 'package:rsvp_reader/core/platform/providers.dart';

/// Test the actual import flow to see what's happening.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  test('Import controller saves book to database and storage', () async {
    final docsDir = await getApplicationDocumentsDirectory();
    final epubsDir = Directory('${docsDir.path}/epubs');

    // ignore: avoid_print
    // ignore: avoid_print
    print('\n=== IMPORT CONTROLLER TEST ===');
    // ignore: avoid_print
    // ignore: avoid_print
    print('EPUBs directory: ${epubsDir.path}');
    // ignore: avoid_print
    // ignore: avoid_print
    print('EPUBs directory exists: ${epubsDir.existsSync()}');

    // Create a minimal test EPUB (just some bytes)
    final testEpubBytes = Uint8List.fromList([
      0x50, 0x4B, 0x03, 0x04, // ZIP magic number
      // ... minimal EPUB structure would go here
    ]);

    final db = AppDatabase();
    final storage = FileSystemDocumentStorage();

    try {
      // Manually save a file and insert into database (simulating what import does)
    // ignore: avoid_print
    // ignore: avoid_print
      print('\nStep 1: Save file to storage');
      final storageKey = await storage.saveDocument(testEpubBytes, 'test.epub');
    // ignore: avoid_print
    // ignore: avoid_print
      print('Saved with key: $storageKey');

      // Verify file exists
      final savedFile = File('${epubsDir.path}/$storageKey');
    // ignore: avoid_print
    // ignore: avoid_print
      print('File exists: ${savedFile.existsSync()}');
      if (savedFile.existsSync()) {
        final size = await savedFile.length();
    // ignore: avoid_print
    // ignore: avoid_print
        print('File size: $size bytes');
      }

    // ignore: avoid_print
    // ignore: avoid_print
      print('\nStep 2: Insert into database');
      final bookId = await db.insertBook(
        BooksCompanion.insert(
          title: 'Test Import Book',
          author: const Value('Test Author'),
          storageKey: storageKey,
        ),
      );
    // ignore: avoid_print
    // ignore: avoid_print
      print('Inserted book with ID: $bookId');

    // ignore: avoid_print
    // ignore: avoid_print
      print('\nStep 3: Verify in database');
      final books = await db.getAllBooks();
    // ignore: avoid_print
    // ignore: avoid_print
      print('Books in database: ${books.length}');

      for (final book in books) {
    // ignore: avoid_print
    // ignore: avoid_print
        print('  - ID: ${book.id}, Title: ${book.title}');
    // ignore: avoid_print
    // ignore: avoid_print
        print('    StorageKey: ${book.storageKey}');

        // Check if file exists
        final epubFile = File('${epubsDir.path}/${book.storageKey}');
    // ignore: avoid_print
    // ignore: avoid_print
        print('    File exists: ${epubFile.existsSync()}');
      }

      expect(books.length, greaterThan(0));
      expect(savedFile.existsSync(), isTrue);

    // ignore: avoid_print
    // ignore: avoid_print
      print('\n✅ Import simulation passed');

      // Clean up
      await storage.deleteDocument(storageKey);
      await (db.delete(db.books)..where((t) => t.id.equals(bookId))).go();

    } finally {
      await db.closeDatabase();
    }
  });

  test('Check if database file is being recreated', () async {
    final docsDir = await getApplicationDocumentsDirectory();
    final dbPath = '${docsDir.path}/db.sqlite';

    // ignore: avoid_print
    // ignore: avoid_print
    print('\n=== DATABASE FILE CHECK ===');

    final dbFile = File(dbPath);
    // ignore: avoid_print
    // ignore: avoid_print
    print('Database path: $dbPath');
    // ignore: avoid_print
    // ignore: avoid_print
    print('Database exists: ${dbFile.existsSync()}');

    if (dbFile.existsSync()) {
      final stat = dbFile.statSync();
    // ignore: avoid_print
    // ignore: avoid_print
      print('Database size: ${stat.size} bytes');
    // ignore: avoid_print
    // ignore: avoid_print
      print('Last modified: ${stat.modified}');
    }

    // Open database and check schema
    final db = AppDatabase();

    try {
      // Try to query the books table
      final books = await db.getAllBooks();
    // ignore: avoid_print
    // ignore: avoid_print
      print('\nQuery successful - books table exists');
    // ignore: avoid_print
    // ignore: avoid_print
      print('Books count: ${books.length}');

    } catch (e) {
    // ignore: avoid_print
    // ignore: avoid_print
      print('\n❌ Error querying database: $e');
      rethrow;
    } finally {
      await db.closeDatabase();
    }
  });
}
