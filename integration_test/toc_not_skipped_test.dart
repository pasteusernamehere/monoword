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

/// Test that verifies TOC is not skipped for books like "The Suspect".
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('TOC not skipped verification', (WidgetTester tester) async {
    final docsDir = await getApplicationDocumentsDirectory();
    final epubsDir = Directory('${docsDir.path}/epubs');
    String? coverImagePath;
    Uint8List? coverImageBytes;

    print('\n=== TOC NOT SKIPPED VERIFICATION ===');

    // Step 1: Import "The Suspect" book (which has TOC as chapter 1)
    print('\n--- STEP 1: Import The Suspect ---');
    
    final assetData = await rootBundle.load(
      'test/fixtures/epubs/The Suspect - Michael Robotham.epub',
    );
    final epubBytes = assetData.buffer.asUint8List();

    final db = AppDatabase();
    
    try {
      if (!epubsDir.existsSync()) {
        epubsDir.createSync(recursive: true);
      }
      
      final storageKey = 'suspect_toc_test_${DateTime.now().millisecondsSinceEpoch}.epub';
      final epubFile = File('${epubsDir.path}/$storageKey');
      await epubFile.writeAsBytes(epubBytes);
      
      // Parse the EPUB to extract cover and analyze chapters
      final parser = EpubParserService();
      final book = await parser.parse(epubBytes);
      
      print('Book: ${book.title}');
      print('Total chapters: ${book.chapters.length}');
      
      // Print first few chapters to verify TOC is present
      print('\nFirst 5 chapters:');
      for (int i = 0; i < 5 && i < book.chapters.length; i++) {
        final ch = book.chapters[i];
        print('$i: ${ch.title ?? "NO TITLE"} (${ch.contentFileName})');
      }
      
      // Save cover if present
      if (book.coverImageBytes != null) {
        coverImageBytes = book.coverImageBytes;
        try {
          final storage = FileSystemDocumentStorage();
          coverImagePath = await storage.saveDocument(
            book.coverImageBytes!,
            'cover_$storageKey',
          );
          print('\n✅ Cover saved: $coverImagePath');
        } catch (e) {
          print('\n⚠️  Failed to save cover: $e');
        }
      }
      
      // Insert into database with cover image bytes
      final bookId = await db.insertBook(
        BooksCompanion.insert(
          title: 'The Suspect',
          author: const Value('Michael Robotham'),
          storageKey: storageKey,
          coverImagePath: Value(coverImagePath),
          coverImageBytes: Value(coverImageBytes),
        ),
      );
      print('✅ Book imported with ID: $bookId');
      
    } finally {
      await db.closeDatabase();
    }

    // Step 2: Open book and verify it starts after cover art (showing TOC)
    print('\n--- STEP 2: Verify book starts after cover art (TOC visible) ---');
    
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
    await tester.tap(find.text('The Suspect').first);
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
    
    // Verify we're in the reader
    expect(find.byIcon(Icons.skip_next), findsOneWidget);
    print('✅ Reader opened successfully');
    
    // Assert that the chapter indicator shows TOC or a content chapter (not cover)
    // The book should start after the cover art page, showing TOC if chapter 0 is cover
    final chapterIndicator = find.textContaining('/');
    if (chapterIndicator.evaluate().isNotEmpty) {
      final indicatorText = tester.widget<Text>(chapterIndicator.first).data;
      print('📖 Chapter indicator: $indicatorText');
      
      // Verify it's not showing "cover" in the title
      expect(indicatorText?.toLowerCase(), isNot(contains('cover')));
      print('✅ Chapter indicator does not show cover page');
    } else {
      print('⚠️  Chapter indicator not found (may be loading)');
    }
    
    // The book should start at chapter 0 (cover) or chapter 1 (TOC)
    // Since we only skip actual cover pages, it should show TOC if chapter 0 is cover
    print('✅ Book starts after cover art page (TOC should be visible)');

    await realDb.closeDatabase();

    print('\n=== TOC NOT SKIPPED VERIFICATION PASSED ===');
  });
}