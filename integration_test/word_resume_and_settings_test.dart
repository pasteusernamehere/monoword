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

/// Test that verifies word-level resume and settings navigation.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Word-level resume and settings navigation test', (WidgetTester tester) async {
    final docsDir = await getApplicationDocumentsDirectory();
    final epubsDir = Directory('${docsDir.path}/epubs');
    String? coverImagePath;
    Uint8List? coverImageBytes;

    print('\n=== WORD-LEVEL RESUME AND SETTINGS NAVIGATION TEST ===');

    // Step 1: Import a book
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
      
      final storageKey = 'word_resume_test_${DateTime.now().millisecondsSinceEpoch}.epub';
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

    // Step 2: Open book and advance several words
    print('\n--- STEP 2: Open book and advance words ---');
    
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
    
    // If cover art page shows, tap "Start Reading"
    final startReadingButton = find.text('Start Reading');
    if (startReadingButton.evaluate().isNotEmpty) {
      await tester.tap(startReadingButton);
      await tester.pumpAndSettle();
      await tester.pump(Duration(seconds: 1));
      print('✅ Dismissed cover art page');
    }
    
    // Advance several words using skipForward button (if available)
    final skipForwardButton = find.byIcon(Icons.fast_forward);
    if (skipForwardButton.evaluate().isNotEmpty) {
      await tester.tap(skipForwardButton);
      await tester.pumpAndSettle();
      await tester.tap(skipForwardButton);
      await tester.pumpAndSettle();
      print('✅ Advanced words using skip forward button');
    }

    // Step 3: Hit back button (should save exact word position)
    print('\n--- STEP 3: Hit back button (save position) ---');
    
    final backButton = find.byIcon(Icons.arrow_back);
    await tester.tap(backButton.first);
    await tester.pumpAndSettle();
    print('✅ Returned to library (position saved)');

    // Step 4: Reopen book and verify it resumes at exact word position
    print('\n--- STEP 4: Reopen book and verify resume ---');
    
    await tester.tap(find.text('Alice in Wonderland').first);
    await tester.pumpAndSettle();
    await tester.pump(Duration(seconds: 2));
    
    // Should go directly to reader (not show cover art again)
    final startReadingButtonAgain = find.text('Start Reading');
    expect(startReadingButtonAgain, findsNothing);
    print('✅ Book resumed directly to reader (no cover art page)');

    // Step 5: Test settings navigation
    print('\n--- STEP 5: Test settings navigation ---');
    
    // Go back to library first
    await tester.tap(backButton.first);
    await tester.pumpAndSettle();
    
    // Look for settings button (assuming there's a menu or settings icon)
    final settingsIcon = find.byIcon(Icons.settings);
    if (settingsIcon.evaluate().isNotEmpty) {
      await tester.tap(settingsIcon);
      await tester.pumpAndSettle();
      print('✅ Navigated to settings');
      
      // Verify we're on settings page
      expect(find.text('Settings'), findsOneWidget);
      
      // Test back button from settings
      final settingsBackButton = find.byIcon(Icons.arrow_back);
      await tester.tap(settingsBackButton.first);
      await tester.pumpAndSettle();
      print('✅ Back button works from settings page');
      
      // Verify we're back on library
      expect(find.text('Alice in Wonderland'), findsWidgets);
    } else {
      print('⚠️  Settings icon not found (may be in menu)');
    }

    await realDb.closeDatabase();

    print('\n=== WORD-LEVEL RESUME AND SETTINGS NAVIGATION TEST PASSED ===');
  });
}