import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path_provider/path_provider.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:rsvp_reader/core/storage/database.dart';
import 'package:rsvp_reader/core/storage/database_provider.dart';
import 'package:rsvp_reader/app/router.dart';
import 'package:rsvp_reader/features/epub_import/application/epub_parser_service.dart';
import 'package:rsvp_reader/core/platform/providers.dart';

// ignore_for_file: avoid_print

/// Test that verifies cover page back button works without tapping Start Reading.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Cover page back button verification', (WidgetTester tester) async {
    final docsDir = await getApplicationDocumentsDirectory();
    final epubsDir = Directory('${docsDir.path}/epubs');
    String? coverImagePath;
    Uint8List? coverImageBytes;

    print('\n=== COVER PAGE BACK BUTTON VERIFICATION ===');

    // Step 1: Import a book with cover
    print('\n--- STEP 1: Import book ---');
    
    final assetData = await rootBundle.load(
      'test/fixtures/epubs/alice_in_wonderland.epub',
    );
    final epubBytes = assetData.buffer.asUint8List();

    final db = AppDatabase();
    
    try {
      if (!epubsDir.existsSync()) {
        epubsDir.createSync(recursive: true);
      }
      
      final storageKey = 'cover_back_test_${DateTime.now().millisecondsSinceEpoch}.epub';
      final epubFile = File('${epubsDir.path}/$storageKey');
      await epubFile.writeAsBytes(epubBytes);
      
      // Parse the EPUB to extract cover
      final parser = EpubParserService();
      final book = await parser.parse(epubBytes);
      
      // Save cover if present
      if (book.coverImageBytes != null) {
        coverImageBytes = book.coverImageBytes;
        try {
          final storage = FileSystemDocumentStorage();
          coverImagePath = await storage.saveDocument(
            book.coverImageBytes!,
            'cover_$storageKey',
          );
          print('✅ Cover saved: $coverImagePath');
        } catch (e) {
          print('⚠️  Failed to save cover: $e');
        }
      }
      
      // Insert into database with cover image bytes
      final bookId = await db.insertBook(
        BooksCompanion.insert(
          title: 'Alice in Wonderland',
          author: const Value('Lewis Carroll'),
          storageKey: storageKey,
          coverImagePath: Value(coverImagePath),
          coverImageBytes: Value(coverImageBytes),
        ),
      );
      print('✅ Book imported with ID: $bookId');
      
    } finally {
      await db.closeDatabase();
    }

    // Step 2: Open book and verify cover art page shows
    print('\n--- STEP 2: Verify cover art page shows ---');
    
    final realDb = AppDatabase();
    
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(realDb),
        ],
        child: MaterialApp.router(
          routerConfig: createRouter(),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // Tap on the book to open reader
    await tester.tap(find.text('Alice in Wonderland').first);
    await tester.pumpAndSettle();
    await tester.pump(Duration(seconds: 2));
    
    // Verify cover art page is showing (Start Reading button should be present)
    final startReadingButton = find.text('Start Reading');
    expect(startReadingButton, findsOneWidget);
    print('✅ Cover art page is showing with "Start Reading" button');

    // Step 3: Tap the back button on the cover art page (WITHOUT tapping Start Reading)
    print('\n--- STEP 3: Tap back button on cover art page ---');
    
    // Find the back button in the top-left corner of the cover art page
    final backButton = find.byIcon(Icons.arrow_back);
    expect(backButton, findsWidgets);
    print('✅ Back button found on cover art page');
    
    // Tap the back button
    await tester.tap(backButton.first);
    await tester.pumpAndSettle();
    print('✅ Tapped back button');

    // Step 4: Verify we're back on the library page
    print('\n--- STEP 4: Verify returned to library ---');
    
    // Verify cover art page is gone (Start Reading button should not be present)
    expect(startReadingButton, findsNothing);
    print('✅ Cover art page dismissed');
    
    // Verify we're on the library page (book title should be visible)
    expect(find.text('Alice in Wonderland'), findsWidgets);
    print('✅ Returned to library page successfully');

    await realDb.closeDatabase();

    print('\n=== COVER PAGE BACK BUTTON VERIFICATION PASSED ===');
  });
}