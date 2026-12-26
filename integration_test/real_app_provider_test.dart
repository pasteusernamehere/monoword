import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path_provider/path_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:rsvp_reader/core/storage/database.dart';
import 'package:rsvp_reader/core/storage/database_provider.dart';
import 'package:rsvp_reader/features/library/application/library_controller.dart';

/// Test that uses the actual app providers to simulate real app behavior.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  test('Real app provider persistence test', () async {
    final docsDir = await getApplicationDocumentsDirectory();
    final dbPath = '${docsDir.path}/db.sqlite';
    final epubsDir = Directory('${docsDir.path}/epubs');

    print('\n=== REAL APP PROVIDER TEST ===');
    print('Database path: $dbPath');
    print('EPUBs directory: ${epubsDir.path}');

    // Check initial state
    final dbFile = File(dbPath);
    print('\nInitial state:');
    print('  Database exists: ${dbFile.existsSync()}');
    print('  EPUBs dir exists: ${epubsDir.existsSync()}');

    // Create a container to hold the providers
    final container = ProviderContainer();
    
    try {
      // Get the database from the provider (this is what the real app uses)
      final db = container.read(databaseProvider);
      
      // Check if database is accessible
      print('\nDatabase accessed via provider');
      
      // Try to get all books
      final books = await db.getAllBooks();
      print('Books in database: ${books.length}');
      
      // If there are no books, this is expected on first run
      if (books.isEmpty) {
        print('\nNo books found (expected on fresh install)');
        
        // Create a test book to verify persistence works
        print('\nCreating test book...');
        
        // Create EPUBs directory if needed
        if (!epubsDir.existsSync()) {
          epubsDir.createSync(recursive: true);
        }
        
        final storageKey = 'provider_test_${DateTime.now().millisecondsSinceEpoch}.epub';
        final epubFile = File('${epubsDir.path}/$storageKey');
        await epubFile.writeAsString('Test content');
        
        final bookId = await db.insertBook(
          BooksCompanion.insert(
            title: 'Provider Test Book',
            author: const Value('Test'),
            storageKey: storageKey,
          ),
        );
        
        print('Inserted book with ID: $bookId');
        
        // Verify it's there
        final booksAfterInsert = await db.getAllBooks();
        print('Books after insert: ${booksAfterInsert.length}');
        expect(booksAfterInsert.length, greaterThan(0));
      }
      
      // Now test the library controller
      print('\nTesting LibraryController...');
      final libraryController = LibraryController(db);
      
      await libraryController.loadBooks();
      
      print('Library state:');
      print('  Loading: ${libraryController.state.isLoading}');
      print('  Error: ${libraryController.state.error}');
      print('  Books count: ${libraryController.state.books.length}');
      
      if (libraryController.state.error != null) {
        print('\n❌ ERROR in LibraryController: ${libraryController.state.error}');
        fail('LibraryController should not have errors: ${libraryController.state.error}');
      }
      
      expect(libraryController.state.books.length, greaterThan(0));
      
      print('\n✅ Real app provider test passed!');
      
    } finally {
      container.dispose();
    }
  });
}
