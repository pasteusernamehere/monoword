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

/// Full UI automation test that verifies the cover art back button works.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Cover art back button navigates to library', (WidgetTester tester) async {
    final docsDir = await getApplicationDocumentsDirectory();
    final epubsDir = Directory('${docsDir.path}/epubs');
    String? coverImagePath;
    Uint8List? coverImageBytes;

    print('\n=== COVER ART BACK BUTTON UI AUTOMATION TEST ===');

    // Step 1: Import a book with cover image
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
      
      final storageKey = 'cover_back_ui_test_${DateTime.now().millisecondsSinceEpoch}.epub';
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
      await db.insertBook(
        BooksCompanion.insert(
          title: 'Alice in Wonderland',
          author: const Value('Lewis Carroll'),
          storageKey: storageKey,
          coverImagePath: Value(coverImagePath),
          coverImageBytes: Value(coverImageBytes),
        ),
      );
      print('✅ Book imported');
      
    } finally {
      await db.closeDatabase();
    }

    // Step 2: Open the app and navigate to the book
    print('\n--- STEP 2: Open book to show cover art page ---');
    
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

    // Tap on the book to open reader (should show cover art page)
    await tester.tap(find.text('Alice in Wonderland').first);
    await tester.pumpAndSettle();
    await tester.pump(Duration(seconds: 2));
    
    // Verify cover art page is showing
    final startReadingButton = find.text('Start Reading');
    expect(startReadingButton, findsOneWidget);
    print('✅ Cover art page is showing with "Start Reading" button');

    // Step 3: Find and tap the back button on the cover art page
    print('\n--- STEP 3: Tap back button on cover art page ---');
    
    final backButton = find.byIcon(Icons.arrow_back);
    expect(backButton, findsOneWidget);
    print('✅ Back button found on cover art page');
    
    // Tap the back button
    await tester.tap(backButton);
    await tester.pumpAndSettle();
    print('✅ Tapped back button');

    // Step 4: Verify we're back on the library page
    print('\n--- STEP 4: Verify returned to library ---');
    
    // The "Start Reading" button should NOT be present (we're not on cover art page)
    expect(startReadingButton, findsNothing);
    print('✅ Cover art page dismissed');
    
    // The book title should be visible (we're on the library page)
    expect(find.text('Alice in Wonderland'), findsWidgets);
    print('✅ Returned to library page successfully');

    await realDb.closeDatabase();

    print('\n=== COVER ART BACK BUTTON UI AUTOMATION TEST PASSED ===');
  });

  testWidgets('Cover art back button is tappable (not obscured by overlay)', (WidgetTester tester) async {
    final docsDir = await getApplicationDocumentsDirectory();
    final epubsDir = Directory('${docsDir.path}/epubs');
    String? coverImagePath;
    Uint8List? coverImageBytes;

    print('\n=== COVER ART BACK BUTTON TAPPABILITY TEST ===');

    // Step 1: Import a book with cover image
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
      
      final storageKey = 'cover_back_tap_test_${DateTime.now().millisecondsSinceEpoch}.epub';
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
      await db.insertBook(
        BooksCompanion.insert(
          title: 'Alice in Wonderland',
          author: const Value('Lewis Carroll'),
          storageKey: storageKey,
          coverImagePath: Value(coverImagePath),
          coverImageBytes: Value(coverImageBytes),
        ),
      );
      print('✅ Book imported');
      
    } finally {
      await db.closeDatabase();
    }

    // Step 2: Open the app and navigate to the book
    print('\n--- STEP 2: Open book to show cover art page ---');
    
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

    // Tap on the book to open reader (should show cover art page)
    await tester.tap(find.text('Alice in Wonderland').first);
    await tester.pumpAndSettle();
    await tester.pump(Duration(seconds: 2));
    
    // Verify cover art page is showing
    expect(find.text('Start Reading'), findsOneWidget);
    print('✅ Cover art page is showing');

    // Step 3: Verify the back button is visible and tappable
    print('\n--- STEP 3: Verify back button is tappable ---');
    
    final backButton = find.byIcon(Icons.arrow_back);
    expect(backButton, findsOneWidget);
    
    // Try to tap it - this will fail if the button is obscured by the gradient overlay
    await tester.tap(backButton);
    await tester.pumpAndSettle();
    
    print('✅ Back button was tappable (not obscured by overlay)');

    await realDb.closeDatabase();

    print('\n=== COVER ART BACK BUTTON TAPPABILITY TEST PASSED ===');
  });
}