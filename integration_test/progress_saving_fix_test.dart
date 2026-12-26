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

/// Test that verifies progress saving fix:
/// - First time opening a book shows cover art page
/// - Reopening a book with saved progress skips cover art page and resumes
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Progress saving fix verification', (WidgetTester tester) async {
    final docsDir = await getApplicationDocumentsDirectory();
    final epubsDir = Directory('${docsDir.path}/epubs');
    String? coverImagePath;

    print('\n=== PROGRESS SAVING FIX TEST ===');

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
      
      final storageKey = 'progress_fix_test_${DateTime.now().millisecondsSinceEpoch}.epub';
      final epubFile = File('${epubsDir.path}/$storageKey');
      await epubFile.writeAsBytes(epubBytes);
      
      // Parse the EPUB to extract cover
      final parser = EpubParserService();
      final book = await parser.parse(epubBytes);
      
      // Save cover if present
      if (book.coverImageBytes != null) {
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
      
      // Insert into database
      final bookId = await db.insertBook(
        BooksCompanion.insert(
          title: 'Alice in Wonderland',
          author: const Value('Lewis Carroll'),
          storageKey: storageKey,
          coverImagePath: Value(coverImagePath),
        ),
      );
      print('✅ Book imported with ID: $bookId');
      
    } finally {
      await db.closeDatabase();
    }

    // Step 2: Open book for first time - should show cover art page
    print('\n--- STEP 2: First open - should show cover art ---');
    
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
    print('✅ First open shows cover art page with "Start Reading" button');

    // Tap Start Reading to enter reader
    await tester.tap(startReadingButton);
    await tester.pumpAndSettle();
    await tester.pump(Duration(seconds: 1));
    print('✅ Entered reader view');

    // Step 3: Navigate to next chapter to create progress
    print('\n--- STEP 3: Create progress by navigating ---');
    
    final nextButton = find.byIcon(Icons.skip_next);
    await tester.tap(nextButton);
    await tester.pumpAndSettle();
    await tester.pump(Duration(seconds: 1));
    print('✅ Navigated to next chapter (progress should be saved)');

    // Step 4: Go back to library
    print('\n--- STEP 4: Return to library ---');
    
    final backButton = find.byIcon(Icons.arrow_back);
    await tester.tap(backButton);
    await tester.pumpAndSettle();
    print('✅ Returned to library');

    // Step 5: Reopen the book - should skip cover art and resume
    print('\n--- STEP 5: Reopen book - should skip cover art ---');
    
    await tester.tap(find.text('Alice in Wonderland').first);
    await tester.pumpAndSettle();
    await tester.pump(Duration(seconds: 2));
    
    // Verify cover art page is NOT showing (should go directly to reader)
    final startReadingButtonAgain = find.text('Start Reading');
    expect(startReadingButtonAgain, findsNothing);
    print('✅ Reopen skips cover art page (no "Start Reading" button)');

    // Verify we're in the reader view (skip_next button should be present)
    expect(find.byIcon(Icons.skip_next), findsOneWidget);
    print('✅ Reader view is showing with navigation controls');

    await realDb.closeDatabase();

    print('\n=== PROGRESS SAVING FIX TEST PASSED ===');
  });
}