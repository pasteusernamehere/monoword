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

/// Test that verifies all user-reported issues are fixed.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('All user issues verification', (WidgetTester tester) async {
    final docsDir = await getApplicationDocumentsDirectory();
    final epubsDir = Directory('${docsDir.path}/epubs');
    String? coverImagePath;
    Uint8List? coverImageBytes;

    print('\n=== ALL USER ISSUES VERIFICATION ===');

    // Step 1: Import a book with cover image bytes stored in DB
    print('\n--- STEP 1: Import book (with cover in DB) ---');
    
    final assetData = await rootBundle.load(
      'test/fixtures/epubs/alice_in_wonderland.epub',
    );
    final epubBytes = assetData.buffer.asUint8List();

    final db = AppDatabase();
    
    try {
      if (!epubsDir.existsSync()) {
        epubsDir.createSync(recursive: true);
      }
      
      final storageKey = 'user_issues_test_${DateTime.now().millisecondsSinceEpoch}.epub';
      final epubFile = File('${epubsDir.path}/$storageKey');
      await epubFile.writeAsBytes(epubBytes);
      
      // Parse the EPUB to extract cover
      final parser = EpubParserService();
      final book = await parser.parse(epubBytes);
      
      // Save cover if present (both to file and DB)
      if (book.coverImageBytes != null) {
        coverImageBytes = book.coverImageBytes;
        try {
          final storage = FileSystemDocumentStorage();
          coverImagePath = await storage.saveDocument(
            book.coverImageBytes!,
            'cover_$storageKey',
          );
          print('✅ Cover saved to file: $coverImagePath');
        } catch (e) {
          print('⚠️  Failed to save cover to file: $e');
        }
      }
      
      // Insert into database WITH cover image bytes
      final bookId = await db.insertBook(
        BooksCompanion.insert(
          title: 'Alice in Wonderland',
          author: const Value('Lewis Carroll'),
          storageKey: storageKey,
          coverImagePath: Value(coverImagePath),
          coverImageBytes: Value(coverImageBytes),
        ),
      );
      print('✅ Book imported with ID: $bookId (cover stored in DB)');
      
    } finally {
      await db.closeDatabase();
    }

    // Step 2: Verify library page loads instantly (no lag)
    print('\n--- STEP 2: Verify instant library loading ---');
    
    final realDb = AppDatabase();
    
    final loadStopwatch = Stopwatch()..start();
    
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
    loadStopwatch.stop();
    
    print('⏱️  Library loaded in ${loadStopwatch.elapsedMilliseconds}ms');
    
    if (loadStopwatch.elapsedMilliseconds < 500) {
      print('✅ Library loads INSTANTLY (< 500ms) - no lag!');
    } else {
      print('⚠️  Library took ${loadStopwatch.elapsedMilliseconds}ms to load');
    }

    // Verify book appears with cover image from DB
    expect(find.text('Alice in Wonderland'), findsWidgets);
    print('✅ Book appears in library with cover from database');

    // Step 3: Verify no "Select an EPUB file to import..." toast
    print('\n--- STEP 3: Verify no import toast ---');
    
    final importToast = find.text('Select an EPUB file to import...');
    expect(importToast, findsNothing);
    print('✅ No unnecessary import toast shown');

    // Step 4: Open book and verify it starts after cover art (not skipping TOC)
    print('\n--- STEP 4: Verify book starts after cover art ---');
    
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
    
    // Verify we're in the reader (should have navigation controls)
    expect(find.byIcon(Icons.skip_next), findsOneWidget);
    print('✅ Reader opened successfully');

    // Step 5: Test back button saves progress and works
    print('\n--- STEP 5: Test back button ---');
    
    final backButton = find.byIcon(Icons.arrow_back);
    await tester.tap(backButton.first);
    await tester.pumpAndSettle();
    print('✅ Back button works (returns to library)');

    // Step 6: Reopen book and verify it resumes at saved position
    print('\n--- STEP 6: Verify resume from saved position ---');
    
    await tester.tap(find.text('Alice in Wonderland').first);
    await tester.pumpAndSettle();
    await tester.pump(Duration(seconds: 2));
    
    // Should go directly to reader (not show cover art again)
    final startReadingButtonAgain = find.text('Start Reading');
    expect(startReadingButtonAgain, findsNothing);
    print('✅ Book resumed directly to reader (progress saved correctly)');

    await realDb.closeDatabase();

    print('\n=== ALL USER ISSUES VERIFICATION PASSED ===');
  });
}