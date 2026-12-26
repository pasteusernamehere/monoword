import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path_provider/path_provider.dart';

import 'package:rsvp_reader/core/storage/database.dart';

/// Test that simulates the EXACT user scenario:
/// 1. Import a book (save file + insert into DB)
/// 2. Force stop the app (close database)
/// 3. Relaunch the app (open new database connection)
/// 4. Check if the book is still there
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  test('User scenario: import book, force stop, relaunch - does it persist?', () async {
    final docsDir = await getApplicationDocumentsDirectory();
    final dbPath = '${docsDir.path}/db.sqlite';
    final epubsDir = Directory('${docsDir.path}/epubs');

    // ignore: avoid_print
    // ignore: avoid_print
    print('\n=== USER SCENARIO TEST ===');
    // ignore: avoid_print
    // ignore: avoid_print
    print('Database: $dbPath');
    // ignore: avoid_print
    // ignore: avoid_print
    print('EPUBs dir: ${epubsDir.path}');

    // Step 1: Simulate importing a book
    // ignore: avoid_print
    // ignore: avoid_print
    print('\n--- STEP 1: Import a book ---');
    
    final db1 = AppDatabase();
    try {
      // Create EPUBs directory if needed
      if (!epubsDir.existsSync()) {
        epubsDir.createSync(recursive: true);
    // ignore: avoid_print
    // ignore: avoid_print
        print('Created EPUBs directory');
      }

      // Save a test EPUB file (simulating what import does)
      final storageKey = 'user_test_${DateTime.now().millisecondsSinceEpoch}.epub';
      final epubFile = File('${epubsDir.path}/$storageKey');
      await epubFile.writeAsString('Test EPUB content for persistence test');
    // ignore: avoid_print
    // ignore: avoid_print
      print('Saved EPUB file: $storageKey');

      // Insert into database (simulating what import does)
      final bookId = await db1.insertBook(
        BooksCompanion.insert(
          title: 'User Test Book',
          author: const Value('Test Author'),
          storageKey: storageKey,
        ),
      );
    // ignore: avoid_print
    // ignore: avoid_print
      print('Inserted book with ID: $bookId');

      // Verify it's there
      final books = await db1.getAllBooks();
    // ignore: avoid_print
    // ignore: avoid_print
      print('Books in DB after import: ${books.length}');
      expect(books.length, greaterThan(0));

    } finally {
      await db1.closeDatabase();
    // ignore: avoid_print
    // ignore: avoid_print
      print('Closed database (simulating force stop)');
    }

    // Step 2: Simulate force stopping the app
    // ignore: avoid_print
    // ignore: avoid_print
    print('\n--- STEP 2: Force stop (database closed) ---');
    await Future.delayed(Duration(seconds: 1)); // Give time for cleanup

    // Step 3: Simulate relaunching the app
    // ignore: avoid_print
    // ignore: avoid_print
    print('\n--- STEP 3: Relaunch app (open new DB connection) ---');
    
    final db2 = AppDatabase();
    try {
      final booksAfterRelaunch = await db2.getAllBooks();
    // ignore: avoid_print
    // ignore: avoid_print
      print('Books in DB after relaunch: ${booksAfterRelaunch.length}');

      if (booksAfterRelaunch.isEmpty) {
    // ignore: avoid_print
    // ignore: avoid_print
        print('\n❌ FAILURE: Book did NOT persist!');
    // ignore: avoid_print
    // ignore: avoid_print
        print('This reproduces the user\'s issue.');
        
        // Check what's on disk
        final dbFile = File(dbPath);
    // ignore: avoid_print
    // ignore: avoid_print
        print('\nDisk check:');
    // ignore: avoid_print
    // ignore: avoid_print
        print('  Database file exists: ${dbFile.existsSync()}');
        if (dbFile.existsSync()) {
    // ignore: avoid_print
    // ignore: avoid_print
          print('  Database file size: ${dbFile.statSync().size} bytes');
        }
        
    // ignore: avoid_print
    // ignore: avoid_print
        print('  EPUBs dir exists: ${epubsDir.existsSync()}');
        if (epubsDir.existsSync()) {
          final files = epubsDir.listSync();
    // ignore: avoid_print
    // ignore: avoid_print
          print('  Files in EPUBs: ${files.length}');
          for (final f in files.take(5)) {
    // ignore: avoid_print
    // ignore: avoid_print
            print('    - ${f.path}');
          }
        }
        
        fail('Book should persist but database is empty after relaunch');
      } else {
    // ignore: avoid_print
    // ignore: avoid_print
        print('\n✅ SUCCESS: Book persisted correctly!');
        
        final book = booksAfterRelaunch.first;
    // ignore: avoid_print
    // ignore: avoid_print
        print('  Title: ${book.title}');
    // ignore: avoid_print
    // ignore: avoid_print
        print('  Storage key: ${book.storageKey}');
        
        // Verify EPUB file still exists
        final epubFile = File('${epubsDir.path}/${book.storageKey}');
    // ignore: avoid_print
    // ignore: avoid_print
        print('  EPUB file exists: ${epubFile.existsSync()}');
        expect(epubFile.existsSync(), isTrue);
      }

    } finally {
      await db2.closeDatabase();
    }

    // ignore: avoid_print
    // ignore: avoid_print
    print('\n=== TEST COMPLETED ===');
  });
}
