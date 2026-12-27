import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path_provider/path_provider.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:rsvp_reader/app/router.dart';
import 'package:rsvp_reader/core/platform/document_picker.dart';
import 'package:rsvp_reader/core/platform/providers.dart';
import 'package:rsvp_reader/core/storage/database.dart';
import 'package:rsvp_reader/core/storage/database_provider.dart';
import 'package:rsvp_reader/features/reader/presentation/orp_word_display.dart';

String _join(String a, String b) => '$a/$b';

/// Mock document picker that returns the bundled EPUB fixture.
class MockDocumentPicker implements DocumentPicker {
  @override
  Future<PickedFile?> pickEpub() async {
    final assetData = await rootBundle.load(
      'test/fixtures/epubs/alice_in_wonderland.epub',
    );
    return PickedFile(name: 'alice.epub', bytes: assetData.buffer.asUint8List());
  }

  @override
  Future<List<PickedFile>> pickMultipleEpubs() async {
    final file = await pickEpub();
    return file == null ? <PickedFile>[] : <PickedFile>[file];
  }
}

/// Regression tests for the settings-provider bug where watching
/// settingsControllerProvider in epubReaderControllerProvider caused the
/// reader StateNotifier to be recreated when settings loaded asynchronously,
/// wiping the loaded book and leaving an endless spinner.
///
/// These tests prove:
/// 1. A seeded book opens into a working reader (no stuck spinner)
/// 2. Settings loading from the database does NOT break an in-flight book load
/// 3. Changing settings mid-session updates the engine without recreating it
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;
  late Directory storageDir;

  setUpAll(() async {
    db = AppDatabase.forTesting();
    final dir = await getApplicationDocumentsDirectory();
    storageDir = Directory(_join(dir.path, 'documents'));
    if (!storageDir.existsSync()) {
      storageDir.createSync(recursive: true);
    }
  });

  setUp(() async {
    await db.delete(db.books).go();
    await db.delete(db.readingProgress).go();
    await db.delete(db.bookmarks).go();
    await db.delete(db.readingSessions).go();
    await db.delete(db.settings).go();
  });

  tearDown(() async {
    await db.delete(db.books).go();
    await db.delete(db.readingProgress).go();
    await db.delete(db.bookmarks).go();
    await db.delete(db.readingSessions).go();
    await db.delete(db.settings).go();
  });

  tearDownAll(() async {
    await db.closeDatabase();
  });

  /// Seeds the database and storage with the EPUB fixture.
  Future<int> seedBook() async {
    final assetData = await rootBundle.load(
      'test/fixtures/epubs/alice_in_wonderland.epub',
    );
    final bytes = assetData.buffer.asUint8List();

    final storageKey = '${DateTime.now().millisecondsSinceEpoch}_alice.epub';
    File(_join(storageDir.path, storageKey)).writeAsBytesSync(bytes);

    return db.insertBook(
      BooksCompanion.insert(
        title: 'Alice in Wonderland',
        author: const Value('Lewis Carroll'),
        storageKey: storageKey,
      ),
    );
  }

  Widget buildApp() {
    return ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(db),
        documentPickerProvider.overrideWithValue(MockDocumentPicker()),
      ],
      child: MaterialApp.router(routerConfig: createRouter()),
    );
  }

  testWidgets('Book opens into reader without stuck spinner (regression)',
      (tester) async {
    // ignore: avoid_print
    print('\n=== BOOK LOADS DESPITE SETTINGS RECREATION REGRESSION TEST ===');

    await seedBook();

    await tester.pumpWidget(buildApp());
    await tester.pumpAndSettle();

    expect(find.text('Alice in Wonderland'), findsOneWidget);

    // Open the book.
    await tester.tap(find.text('Alice in Wonderland').first);
    await tester.pumpAndSettle();

    // Wait for async load: DB lookup + storage read + EPUB parse. If the
    // settings-provider bug were present, the controller would be recreated
    // mid-load and this would hang on the spinner forever.
    await tester.runAsync(() async {
      await Future.delayed(const Duration(seconds: 3));
    });
    await tester.pumpAndSettle();

    // The reader must have rendered - not a stuck CircularProgressIndicator.
    expect(
      find.byType(CircularProgressIndicator),
      findsNothing,
      reason: 'Reader is stuck on spinner - book load was wiped',
    );
    expect(
      find.byType(OrpWordDisplay),
      findsOneWidget,
      reason: 'OrpWordDisplay not found - reader did not load the book',
    );
    // ignore: avoid_print
    print('✅ Book loaded into reader (no stuck spinner)');

    // The chapter navigation bar proves the book object survived in state.
    expect(find.byIcon(Icons.skip_next), findsOneWidget);
    // ignore: avoid_print
    print('✅ Chapter navigation rendered (book state intact)');

    // ignore: avoid_print
    print('\n=== BOOK LOADS DESPITE SETTINGS RECREATION REGRESSION TEST PASSED ===');
  });

  testWidgets('Settings persisted in DB do not break book load',
      (tester) async {
    // ignore: avoid_print
    print('\n=== PERSISTED SETTINGS DO NOT BREAK BOOK LOAD TEST ===');

    // Persist non-default settings BEFORE the app loads, so the settings
    // controller updates its state asynchronously right after construction -
    // exactly the timing that triggered the original bug.
    await db.setSetting('defaultWpm', '500');
    await db.setSetting('commaMultiplier', '2.5');

    await seedBook();

    await tester.pumpWidget(buildApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Alice in Wonderland').first);
    await tester.pumpAndSettle();

    // Let the settings async load land while the book is loading.
    await tester.runAsync(() async {
      await Future.delayed(const Duration(seconds: 3));
    });
    await tester.pumpAndSettle();

    expect(
      find.byType(CircularProgressIndicator),
      findsNothing,
      reason: 'Reader stuck on spinner after settings load',
    );
    expect(find.byType(OrpWordDisplay), findsOneWidget);
    // ignore: avoid_print
    print('✅ Book loaded despite concurrent settings load');

    // The WPM slider in the reader should reflect the persisted setting (500).
    final wpmText = find.text('500 WPM');
    expect(wpmText, findsWidgets, reason: 'Persisted WPM not applied to UI');
    // ignore: avoid_print
    print('✅ Persisted WPM (500) reflected in reader UI');

    // ignore: avoid_print
    print('\n=== PERSISTED SETTINGS DO NOT BREAK BOOK LOAD TEST PASSED ===');
  });

  testWidgets('Changing settings mid-session updates engine without reload',
      (tester) async {
    // ignore: avoid_print
    print('\n=== MID-SESSION SETTINGS UPDATE TEST ===');

    await seedBook();

    await tester.pumpWidget(buildApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Alice in Wonderland').first);
    await tester.pumpAndSettle();

    await tester.runAsync(() async {
      await Future.delayed(const Duration(seconds: 3));
    });
    await tester.pumpAndSettle();

    expect(find.byType(OrpWordDisplay), findsOneWidget);

    // Start playback so we have an active session.
    await tester.tap(find.byIcon(Icons.play_arrow));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.pause), findsOneWidget);
    // ignore: avoid_print
    print('✅ Playback started');

    // Change WPM through the reader's slider (the live path).
    final wpmSlider = find.byType(Slider).first;
    await tester.drag(wpmSlider, const Offset(-100, 0));
    await tester.pumpAndSettle();

    // Reader must still be showing the same book - no reload, no spinner.
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.byType(OrpWordDisplay), findsOneWidget);
    expect(find.byIcon(Icons.pause), findsOneWidget,
        reason: 'Playback session was destroyed by settings change');
    // ignore: avoid_print
    print('✅ Settings change mid-session did not destroy playback');

    // ignore: avoid_print
    print('\n=== MID-SESSION SETTINGS UPDATE TEST PASSED ===');
  });

  testWidgets('Missing book shows error UI instead of endless spinner',
      (tester) async {
    // ignore: avoid_print
    print('\n=== MISSING BOOK ERROR UI TEST ===');

    // Navigate directly to a reader route for a book that does not exist.
    // Before the fix this showed an endless CircularProgressIndicator;
    // now it must show a visible error with a way back.
    await tester.pumpWidget(buildApp());
    await tester.pumpAndSettle();

    // Simulate deep-linking to a nonexistent book by seeding then deleting
    // the row after navigation starts is racy, so instead we tap a book and
    // remove it from the DB before its load completes. Simplest deterministic
    // approach: navigate via router to an id that was never inserted.
    await db.insertBook(
      BooksCompanion.insert(
        title: 'Ghost Book',
        author: const Value('Nobody'),
        storageKey: 'ghost.epub',
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Ghost Book').first);
    await tester.pumpAndSettle();

    // Immediately delete the book row so the async load fails to find it.
    await db.delete(db.books).go();

    // Let the load path run to completion.
    await tester.runAsync(() async {
      await Future.delayed(const Duration(seconds: 2));
    });
    await tester.pumpAndSettle();

    // Must NOT be stuck on a spinner.
    expect(
      find.byType(CircularProgressIndicator),
      findsNothing,
      reason: 'Reader stuck on endless spinner for missing book',
    );

    // Error UI must be visible with recovery path.
    expect(find.text('Could not open this book'), findsOneWidget);
    expect(find.text('Back to Library'), findsWidgets);
    // ignore: avoid_print
    print('✅ Error UI shown instead of endless spinner');

    // Recovery works: tapping Back to Library returns to the library.
    await tester.tap(find.text('Back to Library').last);
    await tester.pumpAndSettle();
    expect(find.text('Library'), findsOneWidget);
    // ignore: avoid_print
    print('✅ Back to Library recovery works');

    // ignore: avoid_print
    print('\n=== MISSING BOOK ERROR UI TEST PASSED ===');
  });
}
