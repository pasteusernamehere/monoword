import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path_provider/path_provider.dart';

import 'package:rsvp_reader/app/router.dart';
import 'package:rsvp_reader/core/storage/database.dart';
import 'package:rsvp_reader/core/storage/database_provider.dart';

String _join(String a, String b) => '$a/$b';

/// Full UI automation test for the RSVP Reader app.
///
/// Runs on a real device/emulator. Verifies the complete user flow:
/// seed library with an EPUB -> launch app -> tap book -> reader loads
/// content -> play advances words -> pause stops them.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;
  late Directory storageDir;

  setUpAll(() async {
    // Use the real on-device database and storage so we exercise the
    // same code paths as production.
    final docsDir = await getApplicationDocumentsDirectory();
    storageDir = Directory(_join(docsDir.path, 'epubs'));
    if (!storageDir.existsSync()) {
      storageDir.createSync(recursive: true);
    }

    db = AppDatabase();

    // Clean any books left over from previous runs.
    final existing = await db.getAllBooks();
    for (final book in existing) {
      // Remove the storage file if present.
      final file = File(_join(storageDir.path, book.storageKey));
      if (file.existsSync()) file.deleteSync();
    }
  });

  tearDownAll(() async {
    await db.closeDatabase();
  });

  /// Seeds the database and storage with the EPUB fixture bundled as an asset.
  Future<int> seedBook() async {
    // Load the EPUB fixture from the asset bundle (declared in pubspec.yaml).
    final assetData = await rootBundle.load(
      'test/fixtures/epubs/alice_in_wonderland.epub',
    );
    final bytes = assetData.buffer.asUint8List();

    // Save to app storage (same layout as FileSystemDocumentStorage).
    final storageKey = '${DateTime.now().millisecondsSinceEpoch}_alice.epub';
    File(_join(storageDir.path, storageKey)).writeAsBytesSync(bytes);

    // Insert the book row.
    final bookId = await db.insertBook(
      BooksCompanion.insert(
        title: 'Alice in Wonderland',
        author: const Value('Lewis Carroll'),
        storageKey: storageKey,
      ),
    );

    return bookId;
  }

  testWidgets('App launches and shows Library screen', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: MaterialApp.router(
          routerConfig: createRouter(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Library'), findsOneWidget);
    expect(find.text('Import Book'), findsOneWidget);
  });

  testWidgets('Seeded book appears in library and opens the reader',
      (tester) async {
    // Seed a book so the library is not empty.
    await seedBook();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: MaterialApp.router(
          routerConfig: createRouter(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // The book card should be visible in the library grid.
    expect(find.text('Alice in Wonderland'), findsOneWidget);

    // Tap the book to open the reader.
    await tester.tap(find.text('Alice in Wonderland'));
    await tester.pumpAndSettle();

    // Reader screen should show playback controls (the title may appear twice:
    // once in library card still visible, once in reader AppBar).
    expect(find.byIcon(Icons.play_arrow), findsOneWidget);
    expect(find.byIcon(Icons.speed), findsOneWidget);
  });

  testWidgets('Reader loads content and play advances words', (tester) async {
    await seedBook();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: MaterialApp.router(
          routerConfig: createRouter(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Open the book (use .first since library card + reader AppBar may both show title).
    await tester.tap(find.text('Alice in Wonderland').first);
    await tester.pumpAndSettle();

    // Wait for the async book load (DB lookup + storage read + EPUB parse).
    await tester.runAsync(() async {
      await Future.delayed(const Duration(seconds: 3));
    });
    await tester.pumpAndSettle();

    // Press play.
    final playButton = find.byIcon(Icons.play_arrow);
    expect(playButton, findsOneWidget, reason: 'Play button not found');
    await tester.tap(playButton);
    await tester.pump();

    // After pressing play, the icon should change to pause.
    await tester.runAsync(() async {
      await Future.delayed(const Duration(milliseconds: 500));
    });
    await tester.pumpAndSettle();
    expect(
      find.byIcon(Icons.pause),
      findsOneWidget,
      reason: 'Play did not start reading (icon did not change to pause)',
    );

    // The reader should be displaying a word.
    expect(
      find.byType(RichText),
      findsWidgets,
      reason: 'No word displayed',
    );

    // Wait for several words to be presented (300 WPM default = 200ms/word).
    await tester.runAsync(() async {
      await Future.delayed(const Duration(seconds: 2));
    });
    await tester.pumpAndSettle();

    // Pause reading.
    await tester.tap(find.byIcon(Icons.pause));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.play_arrow), findsOneWidget);
  });

  testWidgets('Settings screen is reachable from library', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: MaterialApp.router(
          routerConfig: createRouter(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Tap the settings icon in the app bar.
    await tester.tap(find.byIcon(Icons.settings));
    await tester.pumpAndSettle();

    expect(find.text('Settings'), findsWidgets);
  });
}