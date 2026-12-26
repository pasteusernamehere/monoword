import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path_provider/path_provider.dart';

import 'package:rsvp_reader/core/storage/database.dart';

/// Test that reproduces the exact user scenario:
/// 1. Check initial state (fresh install)
/// 2. Simulate what happens when a book is imported
/// 3. Close and reopen database connection
/// 4. Verify data persists
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  test('Complete persistence scenario - fresh install to restart', () async {
    final docsDir = await getApplicationDocumentsDirectory();
    final dbPath = '${docsDir.path}/db.sqlite';
    final epubsDir = Directory('${docsDir.path}/epubs');

    print('\n=== COMPLETE PERSISTENCE SCENARIO ===');
    print('Step 1: Check initial state (fresh install)');
    
    // Check if database exists
    final dbFile = File(dbPath);
    print('  Database file exists: ${dbFile.existsSync()}');
    
    // Check if EPUBs directory exists
    print('  EPUBs directory exists: ${epubsDir.existsSync()}');
    
    if (epubsDir.existsSync()) {
      final files = epubsDir.listSync();
      print('  Files in EPUBs: ${files.length}');
    }

    // Open database (this should create it if it doesn't exist)
    print('\nStep 2: Open database connection');
    final db = AppDatabase();
    
    try {
      // Check if books table exists and is empty
      final books = await db.getAllBooks();
      print('  Books in database: ${books.length}');
      
      // This is expected to be 0 on fresh install
      expect(books.isEmpty, isTrue, reason: 'Fresh install should have no books');
      
    } finally {
      await db.closeDatabase();
    }

    // Now simulate what happens when a book is imported
    print('\nStep 3: Simulate book import');
    
    final db2 = AppDatabase();
    try {
      // Create EPUBs directory if it doesn't exist
      if (!epubsDir.existsSync()) {
        epubsDir.createSync(recursive: true);
        print('  Created EPUBs directory');
      }
      
      // Create a test EPUB file
      final storageKey = 'test_book_${DateTime.now().millisecondsSinceEpoch}.epub';
      final epubFile = File('${epubsDir.path}/$storageKey');
      await epubFile.writeAsString('Test EPUB content');
      print('  Created test EPUB file: $storageKey');
      
      // Insert into database
      final bookId = await db2.insertBook(
        BooksCompanion.insert(
          title: 'Test Persistence Book',
          author: const Value('Test Author'),
          storageKey: storageKey,
        ),
      );
      print('  Inserted book with ID: $bookId');
      
      // Verify it's in the database
      final booksAfterInsert = await db2.getAllBooks();
      print('  Books after insert: ${booksAfterInsert.length}');
      expect(booksAfterInsert.length, equals(1));
      
    } finally {
      await db2.closeDatabase();
    }

    // Now close the database and reopen it (simulating app restart)
    print('\nStep 4: Close and reopen database (simulate app restart)');
    
    final db3 = AppDatabase();
    try {
      final booksAfterRestart = await db3.getAllBooks();
      print('  Books after restart: ${booksAfterRestart.length}');
      
      if (booksAfterRestart.isEmpty) {
        print('\n❌ FAILURE: Books did not persist!');
        fail('Books should persist across app restarts');
      } else {
        print('\n✅ SUCCESS: Books persisted correctly!');
        
        final book = booksAfterRestart.first;
        print('  Book title: ${book.title}');
        print('  Storage key: ${book.storageKey}');
        
        // Verify the EPUB file still exists
        final epubFile = File('${epubsDir.path}/${book.storageKey}');
        print('  EPUB file exists: ${epubFile.existsSync()}');
        expect(epubFile.existsSync(), isTrue);
      }
      
    } finally {
      await db3.closeDatabase();
    }

    print('\n=== TEST COMPLETED ===');
  });
}
