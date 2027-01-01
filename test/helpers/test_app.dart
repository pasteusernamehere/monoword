import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:icu_kit/icu_kit.dart';
import 'package:material_ui/material_ui.dart';
import 'package:monoword/core/platform/providers.dart';
import 'package:monoword/core/storage/database.dart';
import 'package:monoword/core/storage/database_provider.dart';
import 'package:monoword/features/reader/application/epub_reader_controller.dart';
import 'package:monoword/features/settings/application/settings_controller.dart';
import 'package:monoword/main.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import 'epub_builder.dart';
import 'fakes.dart';

/// Drives the real [MonoWordApp] on an in-memory database and file store.
///
/// Works the same in a widget test and on a device.
class TestApp {
  TestApp(this.tester, {Locale locale = const Locale('en', 'US')}) {
    // The tests look for text, whatever the language of the device.
    tester.platformDispatcher.localesTestValue = [locale];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    wakelockPlusPlatformInstance = wakelock;
    addTearDown(db.close);
    if (!isDevice) {
      // The size of a phone; the default is a small landscape window.
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.625;
      addTearDown(tester.view.reset);
    }
  }

  final WidgetTester tester;
  final db = AppDatabase.forTesting();
  final storage = InMemoryDocumentStorage();
  final picker = FakeDocumentPicker();
  var shares = FakeSharedFileReceiver();
  final wakelock = FakeWakelock();

  bool get isDevice => tester.binding is LiveTestWidgetsFlutterBinding;

  static const chapterCount = 10;
  static const wordsPerChapter = 40;

  /// A ten-chapter book in which every word names its own position: "c2w7" is
  /// word 7 of chapter index 2.
  static final Uint8List numberedBook = buildEpub(
    title: 'Numbered Book',
    chapters: {
      for (var c = 0; c < chapterCount; c++)
        'Chapter ${c + 1}': '<p>${List.generate(
          wordsPerChapter,
          (w) => 'c${c}w$w',
        ).join(' ')}</p>',
    },
  );

  static bool _icuReady = false;
  bool _launched = false;

  /// Starts the app. Calling it again restarts the app on the same data.
  Future<void> launch() async {
    // Like the plugin's, the stream belongs to one run of the app.
    if (_launched) {
      shares = FakeSharedFileReceiver();
      // Without this the navigator's global key would carry the old screens
      // over into the new run.
      await tester.pumpWidget(const SizedBox());
    }
    _launched = true;

    if (!_icuReady) {
      _icuReady = true;
      await tester.runAsync(IcuKit.init);
    }
    await tester.pumpWidget(
      ProviderScope(
        key: UniqueKey(),
        overrides: [
          databaseProvider.overrideWithValue(db),
          documentStorageProvider.overrideWithValue(storage),
          documentPickerProvider.overrideWithValue(picker),
          sharedFileReceiverProvider.overrideWithValue(shares),
        ],
        child: const MonoWordApp(),
      ),
    );
    await settle();
  }

  /// Waits until database and file work is done and nothing is animating.
  Future<void> settle() async {
    var quiet = 0;
    for (var i = 0; i < 100 && quiet < 3; i++) {
      // Real asynchronous work does not advance in a widget test's fake time.
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 5)),
      );
      await tester.pump(const Duration(milliseconds: 50));
      quiet = tester.binding.hasScheduledFrame ? 0 : quiet + 1;
    }
  }

  Future<void> tap(Finder finder) async {
    await tester.tap(finder);
    await settle();
  }

  /// The system back button or gesture.
  Future<void> systemBack() async {
    await tester.binding.handlePopRoute();
    await settle();
  }

  /// Runs real asynchronous work, such as a database query.
  Future<T> run<T>(Future<T> Function() work) async =>
      (await tester.runAsync(work)) as T;

  /// Adds a book to the library, optionally with saved progress.
  Future<int> addBook({
    String title = 'Numbered Book',
    Uint8List? epub,
    Uint8List? cover,
    int? chapter,
    int word = 0,
  }) =>
      run(() async {
        final id = await db.insertBook(
          BooksCompanion.insert(
            title: title,
            author: const Value('Test Author'),
            storageKey: await storage.saveDocument(
              epub ?? numberedBook,
              '$title.epub',
            ),
            // Tests use the same file for several books.
            contentHash: title,
            coverImageBytes: Value(cover),
          ),
        );
        if (chapter != null) {
          await db.saveProgress(
            ReadingProgressCompanion.insert(
              bookId: id,
              chapterIndex: Value(chapter),
              wordIndex: Value(word),
            ),
          );
        }
        return id;
      });

  /// Scrolls the library to a book. A small screen shows one at a time.
  Future<void> showBook(String title) async {
    await tester.scrollUntilVisible(find.text(title), 200);
    await settle();
  }

  /// Opens a book from the library.
  Future<void> openBook(String title) async {
    await showBook(title);
    await tap(find.text(title));
  }

  /// Launches the app and opens a new book at the given position.
  Future<int> openReader({int chapter = 1, int word = 0}) async {
    final id = await addBook(chapter: chapter, word: word);
    await launch();
    await openBook('Numbered Book');
    return id;
  }

  ProviderContainer get container =>
      ProviderScope.containerOf(tester.element(find.byType(MaterialApp)));

  EpubReaderState get reader => container.read(epubReaderControllerProvider);
  UserSettings get settings => container.read(settingsControllerProvider);

  /// The word on the reader screen, by position.
  (int chapter, int word) get position =>
      (reader.currentChapterIndex, reader.currentWordIndex);

  /// Lets time pass without expecting a frame, as in a hidden app.
  Future<void> wait(Duration duration) => isDevice
      ? tester.runAsync(() => Future<void>.delayed(duration))
      : tester.pump(duration);

  /// Lets time pass until [done] or about [limit] has passed.
  Future<void> pumpUntil(
    bool Function() done, {
    Duration limit = const Duration(seconds: 60),
  }) async {
    const step = Duration(milliseconds: 50);
    for (var t = Duration.zero; t < limit && !done(); t += step) {
      await tester.pump(step);
    }
  }
}
