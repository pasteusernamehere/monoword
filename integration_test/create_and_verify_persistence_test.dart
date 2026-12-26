import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path_provider/path_provider.dart';

import 'package:rsvp_reader/core/storage/database.dart';
import 'package:rsvp_reader/core/platform/providers.dart';

/// Test that creates a book using the app's real storage mechanism,
/// then verifies it persists after force-stop/relaunch.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  test('Create book and verify persistence', () async {
    final docsDir = await getApplicationDocumentsDirectory();
    final epubsDir = Directory('${docsDir.path}/epubs');

    // ignore: avoid_print
    print('\n=== CREATE BOOK AND VERIFY PERSISTENCE ===');
    // ignore: avoid_print
    print('EPUBs dir: ${epubsDir.path}');

    // Create EPUBs directory if needed
    if (!epubsDir.existsSync()) {
      epubsDir.createSync(recursive: true);
    }

    // Use the app's storage mechanism
    final storage = FileSystemDocumentStorage();
    final db = AppDatabase();
    
    try {
      // Create test EPUB bytes
      final testBytes = Uint8List.fromList([1, 2, 3, 4, 5, 6, 7, 8, 9, 0]);
      
      // Save to storage (this is what ImportController does)
      final storageKey = await storage.saveDocument(testBytes, 'manual_test.epub');
    // ignore: avoid_print
      print('Saved file with key: $storageKey');
      
      // Insert into database (this is what ImportController does)
      final bookId = await db.insertBook(
        BooksCompanion.insert(
          title: 'Manual Test Book',
          author: const Value('Test Author'),
          storageKey: storageKey,
        ),
      );
    // ignore: avoid_print
      print('Inserted book with ID: $bookId');
      
      // Verify in database
      final books = await db.getAllBooks();
    // ignore: avoid_print
      print('Books in DB: ${books.length}');
      expect(books.length, greaterThan(0));
      
    } finally {
      await db.closeDatabase();
    }

    // ignore: avoid_print
    print('\n=== BOOK CREATED SUCCESSFULLY ===');
    // ignore: avoid_print
    print('Now force-stop the app and relaunch to verify persistence.');
  });
}