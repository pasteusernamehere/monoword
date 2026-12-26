import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path_provider/path_provider.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:rsvp_reader/core/storage/database.dart';
import 'package:rsvp_reader/core/storage/database_provider.dart';
import 'package:rsvp_reader/core/platform/providers.dart';
import 'package:rsvp_reader/features/library/presentation/library_screen.dart';
import 'package:rsvp_reader/core/platform/document_picker.dart';

/// Test that reproduces the EXACT user scenario on the REAL installed app:
/// 1. Launch app (fresh install)
/// 2. Import a book via FAB using real on-device database
/// 3. Verify files exist on disk via File IO (in SAME test process, before teardown)
/// 4. Close database (simulating force stop)
/// 5. Reopen database (simulating relaunch)
/// 6. Verify book persists
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Real app: import via FAB, verify files on disk, verify persistence', (WidgetTester tester) async {
    final docsDir = await getApplicationDocumentsDirectory();
    final dbPath = '${docsDir.path}/db.sqlite';
    final epubsDir = Directory('${docsDir.path}/epubs');

    print('\n=== REAL APP PERSISTENCE TEST - FILE IO VERIFICATION ===');
    print('Database: $dbPath');
    print('EPUBs dir: ${epubsDir.path}');

    // Step 1: Check initial state (fresh install)
    print('\n--- STEP 1: Fresh install state ---');
    final dbFile = File(dbPath);
    print('Database exists: ${dbFile.existsSync()}');
    print('EPUBs dir exists: ${epubsDir.existsSync()}');

    // Step 2: Create a mock document picker that returns a real EPUB from assets
    print('\n--- STEP 2: Set up mock document picker ---');
    
    final assetData = await rootBundle.load(
      'test/fixtures/epubs/alice_in_wonderland.epub',
    );
    final epubBytes = assetData.buffer.asUint8List();
    print('Read EPUB from assets: ${epubBytes.length} bytes');

    // Step 3: Build the app with real LibraryScreen and mock picker
    print('\n--- STEP 3: Build LibraryScreen with mock picker ---');
    
    final db = AppDatabase();
    
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          documentPickerProvider.overrideWithValue(MockDocumentPicker(epubBytes, 'alice_in_wonderland.epub')),
        ],
        child: const MaterialApp(
          home: LibraryScreen(),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // Step 4: Tap the FAB to import a book
    print('\n--- STEP 4: Tap FAB to import book ---');
    
    final fab = find.byType(FloatingActionButton);
    expect(fab, findsOneWidget);
    
    await tester.tap(fab);
    await tester.pumpAndSettle();
    
    // Wait for import to complete
    await tester.pump(Duration(seconds: 2));
    
    print('✅ Import completed');

    // Step 5: Check if book appears in library
    print('\n--- STEP 5: Verify book appears in library ---');
    
    await tester.pumpAndSettle();
    
    // Look for the book title (should be "Alice's Adventures in Wonderland" or similar)
    final bookTitles = find.textContaining('Alice');
    if (bookTitles.evaluate().isEmpty) {
      print('❌ Book does not appear in library!');
      
      // Check database directly
      final books = await db.getAllBooks();
      print('Books in DB: ${books.length}');
      for (final book in books) {
        print('  - ${book.title} (${book.storageKey})');
      }
      
      fail('Imported book should appear in library');
    }
    
    print('✅ Book appears in library');

    // Step 6: Verify files exist on disk via File IO (IN SAME TEST PROCESS)
    print('\n--- STEP 6: Verify files exist on disk via File IO ---');
    
    final books = await db.getAllBooks();
    print('Books in DB: ${books.length}');
    expect(books.length, greaterThan(0));
    
    // Check database file exists
    print('Database file exists: ${dbFile.existsSync()}');
    if (dbFile.existsSync()) {
      print('Database file size: ${dbFile.statSync().size} bytes');
    }
    
    // Check EPUBs directory and files
    if (epubsDir.existsSync()) {
      final files = epubsDir.listSync();
      print('Files in EPUBs directory: ${files.length}');
      for (final file in files) {
        final fileSize = await File(file.path).length();
        print('  - ${file.path} ($fileSize bytes)');
        
        // Verify file is readable
        final bytes = await File(file.path).readAsBytes();
        print('    Readable: ${bytes.length} bytes');
      }
    } else {
      print('❌ EPUBs directory does not exist!');
      fail('EPUBs directory should exist after import');
    }

    // Step 7: Close database (simulating force stop)
    print('\n--- STEP 7: Close database (simulating force stop) ---');
    await db.closeDatabase();
    print('Database closed');
    
    await Future.delayed(Duration(seconds: 1));

    // Step 8: Reopen database (simulating relaunch)
    print('\n--- STEP 8: Reopen database (simulating relaunch) ---');
    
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
        
        print('  EPUBs dir exists: ${epubsDir.existsSync()}');
        if (epubsDir.existsSync()) {
          final files = epubsDir.listSync();
          print('  Files in EPUBs: ${files.length}');
        }
        
        fail('Book should persist but database is empty after relaunch');
      } else {
        print('\n✅ SUCCESS: Book persisted correctly!');
        
        final book = booksAfterRelaunch.first;
        print('  Title: ${book.title}');
        print('  Storage key: ${book.storageKey}');
        
        // Verify EPUB file still exists
        final epubFile = File('${epubsDir.path}/${book.storageKey}');
        print('  EPUB file exists: ${epubFile.existsSync()}');
        expect(epubFile.existsSync(), isTrue);
        
        // Verify file is readable
        final bytes = await epubFile.readAsBytes();
        print('  EPUB file readable: ${bytes.length} bytes');
      }

    } finally {
      await db2.closeDatabase();
    }

    print('\n=== TEST COMPLETED ===');
  });
}

/// Mock document picker for testing
class MockDocumentPicker implements DocumentPicker {
  MockDocumentPicker(this._bytes, this._filename);
  
  final Uint8List _bytes;
  final String _filename;

  @override
  Future<PickedFile?> pickEpub() async {
    return PickedFile(bytes: _bytes, name: _filename);
  }

  @override
  Future<List<PickedFile>> pickMultipleEpubs() async {
    final file = await pickEpub();
    return file != null ? [file] : [];
  }
}