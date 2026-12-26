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

/// Test that measures the actual delay when navigating back and reopening a book.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Back navigation delay measurement', (WidgetTester tester) async {
    final docsDir = await getApplicationDocumentsDirectory();
    final epubsDir = Directory('${docsDir.path}/epubs');
    String? coverImagePath;

    print('\n=== BACK NAVIGATION DELAY MEASUREMENT ===');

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
      
      final storageKey = 'delay_test_${DateTime.now().millisecondsSinceEpoch}.epub';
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

    // Step 2: Open book for first time and measure initial load time
    print('\n--- STEP 2: First open - measure initial load ---');
    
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

    // Measure time to open book
    final firstOpenStopwatch = Stopwatch()..start();
    await tester.tap(find.text('Alice in Wonderland').first);
    await tester.pumpAndSettle();
    await tester.pump(Duration(seconds: 2));
    firstOpenStopwatch.stop();
    print('⏱️  First open total time: ${firstOpenStopwatch.elapsedMilliseconds}ms');

    // Tap Start Reading to enter reader
    final startReadingButton = find.text('Start Reading');
    if (startReadingButton.evaluate().isNotEmpty) {
      await tester.tap(startReadingButton);
      await tester.pumpAndSettle();
      await tester.pump(Duration(seconds: 1));
      print('✅ Entered reader view');
    }

    // Step 3: Navigate to next chapter to create progress
    print('\n--- STEP 3: Create progress ---');
    
    final nextButton = find.byIcon(Icons.skip_next);
    await tester.tap(nextButton);
    await tester.pumpAndSettle();
    await tester.pump(Duration(seconds: 1));
    print('✅ Navigated to next chapter');

    // Step 4: Go back to library and measure time
    print('\n--- STEP 4: Back to library - measure time ---');
    
    final backStopwatch = Stopwatch()..start();
    final backButton = find.byIcon(Icons.arrow_back);
    await tester.tap(backButton);
    await tester.pumpAndSettle();
    backStopwatch.stop();
    print('⏱️  Back to library time: ${backStopwatch.elapsedMilliseconds}ms');

    // Step 5: Reopen the book and measure time (this is where the delay should be gone)
    print('\n--- STEP 5: Reopen book - measure time (should be fast with caching) ---');
    
    final reopenStopwatch = Stopwatch()..start();
    await tester.tap(find.text('Alice in Wonderland').first);
    await tester.pumpAndSettle();
    await tester.pump(Duration(seconds: 2));
    reopenStopwatch.stop();
    print('⏱️  Reopen total time: ${reopenStopwatch.elapsedMilliseconds}ms');

    // Verify cover art page is NOT showing (should go directly to reader)
    final startReadingButtonAgain = find.text('Start Reading');
    expect(startReadingButtonAgain, findsNothing);
    print('✅ Reopen skips cover art page');

    // Step 6: Measure delay analysis
    print('\n--- STEP 6: Delay Analysis ---');
    print('First open: ${firstOpenStopwatch.elapsedMilliseconds}ms');
    print('Reopen: ${reopenStopwatch.elapsedMilliseconds}ms');
    
    if (reopenStopwatch.elapsedMilliseconds < firstOpenStopwatch.elapsedMilliseconds) {
      final improvement = firstOpenStopwatch.elapsedMilliseconds - reopenStopwatch.elapsedMilliseconds;
      final percentFaster = (improvement / firstOpenStopwatch.elapsedMilliseconds * 100).toStringAsFixed(1);
      print('✅ Reopen is $percentFaster% faster ($improvement ms improvement)');
    } else {
      print('⚠️  Reopen is not faster than first open - caching may not be working');
    }

    await realDb.closeDatabase();

    print('\n=== BACK NAVIGATION DELAY MEASUREMENT COMPLETED ===');
  });
}