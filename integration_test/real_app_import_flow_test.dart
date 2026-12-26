import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path_provider/path_provider.dart';

import 'package:rsvp_reader/core/storage/database.dart';
import 'package:rsvp_reader/core/platform/providers.dart';

/// Test that uses the ACTUAL app code paths to simulate user import flow.
/// This tests the real FileSystemDocumentStorage and AppDatabase that the app uses.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  test('Real app import flow - does book persist after force stop?', () async {
    final docsDir = await getApplicationDocumentsDirectory();
    final dbPath = '${docsDir.path}/db.sqlite';
    final epubsDir = Directory('${docsDir.path}/epubs');

    print('\n=== REAL APP IMPORT FLOW TEST ===');
    print('Database: $dbPath');
    print('EPUBs dir: ${epubsDir.path}');

    // Check initial state
    final dbFile = File(dbPath);
    print('\nInitial state:');
    print('  Database exists: ${dbFile.existsSync()}');
    print('  EPUBs dir exists: ${epubsDir.existsSync()}');

    // Step 1: Simulate what happens when user imports a book
    // This uses the ACTUAL app code (FileSystemDocumentStorage, AppDatabase)
    print('\n--- STEP 1: Import book (using real app code) ---');
    
    final storage = FileSystemDocumentStorage();
    final db = AppDatabase();
    
    try {
      // Create test EPUB bytes (simulating picked file)
      final testBytes = Uint8List.fromList([1, 2, 3, 4, 5, 6, 7, 8, 9, 0]);
      
      // Save to storage (this is what ImportController does)
      final storageKey = await storage.saveDocument(testBytes, 'test_book.epub');
      print('Saved file with key: $storageKey');
      
      // Verify file exists
      final savedFile = File('${epubsDir.path}/$storageKey');
      print('File exists: ${savedFile.existsSync()}');
      expect(savedFile.existsSync(), isTrue);
      
      // Insert into database (this is what ImportController does)
      final bookId = await db.insertBook(
        BooksCompanion.insert(
          title: 'Real App Test Book',
          author: const Value('Test Author'),
          storageKey: storageKey,
        ),
      );
      print('Inserted book with ID: $bookId');
      
      // Verify in database
      final books = await db.getAllBooks();
      print('Books in DB: ${books.length}');
      expect(books.length, greaterThan(0));
      
    } finally {
      await db.closeDatabase();
      print('Closed database (simulating force stop)');
    }

    // Step 2: Simulate force stop
    print('\n--- STEP 2: Force stop ---');
    await Future.delayed(Duration(seconds: 1));

    // Step 3: Simulate relaunch - open new database connection
    print('\n--- STEP 3: Relaunch app (new DB connection) ---');
    
    final db2 = AppDatabase();
    try {
      final booksAfterRelaunch = await db2.getAllBooks();
      print('Books after relaunch: ${booksAfterRelaunch.length}');

      if (booksAfterRelaunch.isEmpty) {
        print('\n❌ FAILURE: Book did NOT persist!');
        
        // Debug: check what's on disk
        final dbFile = File(dbPath);
        print('\nDisk state:');
        print('  Database file exists: ${dbFile.existsSync()}');
        if (dbFile.existsSync()) {
          print('  Database size: ${dbFile.statSync().size} bytes');
        }
        
        print('  EPUBs dir exists: ${epubsDir.existsSync()}');
        if (epubsDir.existsSync()) {
          final files = epubsDir.listSync();
          print('  Files in EPUBs: ${files.length}');
        }
        
        fail('Book should persist but database is empty');
      } else {
        print('\n✅ SUCCESS: Book persisted!');
        
        final book = booksAfterRelaunch.first;
        print('  Title: ${book.title}');
        print('  Storage key: ${book.storageKey}');
        
        // Verify EPUB file still exists
        final epubFile = File('${epubsDir.path}/${book.storageKey}');
        print('  EPUB file exists: ${epubFile.existsSync()}');
        expect(epubFile.existsSync(), isTrue);
      }

    } finally {
      await db2.closeDatabase();
    }

    print('\n=== TEST COMPLETED ===');
  });
}
