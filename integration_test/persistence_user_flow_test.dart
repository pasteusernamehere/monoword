import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path_provider/path_provider.dart';

import 'package:rsvp_reader/core/storage/database.dart';
import 'package:rsvp_reader/core/platform/providers.dart';

/// Test that simulates the exact user scenario using real app code:
/// 1. Import a book (save file + insert into DB)
/// 2. Close database (simulating force stop)
/// 3. Open new database connection (simulating relaunch)
/// 4. Verify book persists
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  test('User scenario: import, force stop, relaunch - persistence check', () async {
    final docsDir = await getApplicationDocumentsDirectory();
    final dbPath = '${docsDir.path}/db.sqlite';
    final epubsDir = Directory('${docsDir.path}/epubs');

    print('\n=== USER SCENARIO PERSISTENCE TEST ===');
    print('Database: $dbPath');
    print('EPUBs dir: ${epubsDir.path}');

    // Step 1: Check initial state (fresh install)
    print('\n--- STEP 1: Fresh install state ---');
    final dbFile = File(dbPath);
    print('Database exists: ${dbFile.existsSync()}');
    print('EPUBs dir exists: ${epubsDir.existsSync()}');

    // Step 2: Simulate importing a book using REAL app code
    print('\n--- STEP 2: Import book (using real FileSystemDocumentStorage + AppDatabase) ---');
    
    final storage = FileSystemDocumentStorage();
    final db = AppDatabase();
    
    try {
      // Create test EPUB bytes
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
          title: 'Test Persistence Book',
          author: const Value('Test Author'),
          storageKey: storageKey,
        ),
      );
      print('Inserted book with ID: $bookId');
      
      // Verify in database
      final books = await db.getAllBooks();
      print('Books in DB after import: ${books.length}');
      expect(books.length, greaterThan(0));
      
    } finally {
      await db.closeDatabase();
      print('Closed database (simulating force stop)');
    }

    // Step 3: Check if files exist on disk
    print('\n--- STEP 3: Verify files on disk ---');
    
    final epubsDirectory = Directory(epubsDir.path);
    if (epubsDirectory.existsSync()) {
      final files = epubsDirectory.listSync();
      print('Files in EPUBs directory: ${files.length}');
      for (final file in files) {
        print('  - ${file.path} (${await File(file.path).length()} bytes)');
      }
    } else {
      print('❌ EPUBs directory does not exist!');
    }

    // Step 4: Simulate force stop (database already closed above)
    print('\n--- STEP 4: Force stop (database closed) ---');
    await Future.delayed(Duration(seconds: 1));

    // Step 5: Relaunch app (open new database connection)
    print('\n--- STEP 5: Relaunch app (new DB connection) ---');
    
    final db2 = AppDatabase();
    try {
      final booksAfterRelaunch = await db2.getAllBooks();
      print('Books in DB after relaunch: ${booksAfterRelaunch.length}');

      if (booksAfterRelaunch.isEmpty) {
        print('\n❌ FAILURE: Book did NOT persist!');
        
        // Debug: check what's on disk
        final dbFile = File(dbPath);
        print('\nDisk state:');
        print('  Database file exists: ${dbFile.existsSync()}');
        if (dbFile.existsSync()) {
          print('  Database size: ${dbFile.statSync().size} bytes');
        }
        
        print('  EPUBs dir exists: ${epubsDirectory.existsSync()}');
        if (epubsDirectory.existsSync()) {
          final files = epubsDirectory.listSync();
          print('  Files in EPUBs: ${files.length}');
        }
        
        fail('Book should persist but database is empty after relaunch');
      } else {
        print('\n✅ SUCCESS: Book persisted correctly!');
        
        final book = booksAfterRelaunch.first;
        print('  Title: ${book.title}');
        print('  Storage key: ${book.storageKey}');
        
        // Verify EPUB file still exists
        final epubFile = File('${epubsDirectory.path}/${book.storageKey}');
        print('  EPUB file exists: ${epubFile.existsSync()}');
        expect(epubFile.existsSync(), isTrue);
      }

    } finally {
      await db2.closeDatabase();
    }

    print('\n=== TEST COMPLETED ===');
  });
}