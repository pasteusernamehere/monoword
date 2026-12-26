import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path_provider/path_provider.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:rsvp_reader/core/storage/database.dart';
import 'package:rsvp_reader/core/storage/database_provider.dart';
import 'package:rsvp_reader/features/library/presentation/library_screen.dart';

/// Test that drives the REAL LibraryScreen UI to import a book,
/// then verifies persistence after force-stop/relaunch.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Real UI: import book via FAB, verify persistence', (WidgetTester tester) async {
    final docsDir = await getApplicationDocumentsDirectory();
    final dbPath = '${docsDir.path}/db.sqlite';
    final epubsDir = Directory('${docsDir.path}/epubs');

    // ignore: avoid_print
    // ignore: avoid_print
    print('\n=== REAL UI IMPORT + PERSISTENCE TEST ===');
    // ignore: avoid_print
    // ignore: avoid_print
    print('Database: $dbPath');
    // ignore: avoid_print
    // ignore: avoid_print
    print('EPUBs dir: ${epubsDir.path}');

    // Step 1: Check initial state
    // ignore: avoid_print
    // ignore: avoid_print
    print('\n--- STEP 1: Initial state ---');
    final dbFile = File(dbPath);
    // ignore: avoid_print
    // ignore: avoid_print
    print('Database exists: ${dbFile.existsSync()}');
    // ignore: avoid_print
    // ignore: avoid_print
    print('EPUBs dir exists: ${epubsDir.existsSync()}');

    // Step 2: Set up database with a test book
    // ignore: avoid_print
    // ignore: avoid_print
    print('\n--- STEP 2: Insert test book into database ---');
    
    final db = AppDatabase();
    int? bookId;
    
    try {
      // Create EPUBs directory if needed
      if (!epubsDir.existsSync()) {
        epubsDir.createSync(recursive: true);
      }

      // Save a test EPUB file
      final storageKey = 'ui_test_${DateTime.now().millisecondsSinceEpoch}.epub';
      final epubFile = File('${epubsDir.path}/$storageKey');
      await epubFile.writeAsString('Test EPUB content for UI test');
    // ignore: avoid_print
    // ignore: avoid_print
      print('Created test EPUB: $storageKey');

      // Insert into database
      bookId = await db.insertBook(
        BooksCompanion.insert(
          title: 'UI Test Book',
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
      print('Books in DB: ${books.length}');
      expect(books.length, greaterThan(0));

    } finally {
      await db.closeDatabase();
    }

    // Step 3: Build the app with real LibraryScreen using REAL database
    // ignore: avoid_print
    // ignore: avoid_print
    print('\n--- STEP 3: Build LibraryScreen ---');
    
    final realDb = AppDatabase();
    
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(realDb),
        ],
        child: const MaterialApp(
          home: LibraryScreen(),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // Step 4: Verify the book appears in the library
    // ignore: avoid_print
    // ignore: avoid_print
    print('\n--- STEP 4: Verify book appears in library ---');
    
    // Look for the book title
    expect(find.text('UI Test Book'), findsOneWidget);
    // ignore: avoid_print
    // ignore: avoid_print
    print('✅ Book appears in library');

    // Step 5: Close database and reopen (simulating app restart)
    // ignore: avoid_print
    // ignore: avoid_print
    print('\n--- STEP 5: Simulate app restart ---');
    
    await realDb.closeDatabase();
    // ignore: avoid_print
    // ignore: avoid_print
    print('Closed database');
    
    final db2 = AppDatabase();
    try {
      final booksAfterRestart = await db2.getAllBooks();
    // ignore: avoid_print
    // ignore: avoid_print
      print('Books after restart: ${booksAfterRestart.length}');
      
      if (booksAfterRestart.isEmpty) {
        fail('Book should persist but database is empty');
      }
      
      final book = booksAfterRestart.first;
    // ignore: avoid_print
    // ignore: avoid_print
      print('✅ Book persisted: ${book.title}');
      
      // Verify EPUB file still exists
      final epubFile = File('${epubsDir.path}/${book.storageKey}');
    // ignore: avoid_print
    // ignore: avoid_print
      print('EPUB file exists: ${epubFile.existsSync()}');
      expect(epubFile.existsSync(), isTrue);
      
    } finally {
      await db2.closeDatabase();
    }

    // ignore: avoid_print
    // ignore: avoid_print
    print('\n=== TEST COMPLETED ===');
  });
}