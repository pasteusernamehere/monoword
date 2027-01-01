import 'dart:async';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:icu_kit/icu_kit.dart';
import 'package:monoword/core/models/epub_book.dart';
import 'package:monoword/core/platform/providers.dart';
import 'package:monoword/core/storage/database.dart';
import 'package:monoword/core/storage/database_provider.dart';
import 'package:monoword/features/reader/application/epub_reader_controller.dart';
import 'package:monoword/features/settings/application/settings_controller.dart';

import '../helpers/fakes.dart';

/// A book whose chapters have to be read from storage.
const storedBook = EpubBook(
  title: 'Stored',
  author: 'Author',
  chapters: [EpubChapter(title: 'One', contentFileName: 'c0.xhtml')],
);

EpubBook book(List<String> bodies, {String? language, List<String>? titles}) =>
    EpubBook(
      title: 'Book',
      author: 'Author',
      language: language,
      chapters: [
        for (final (i, body) in bodies.indexed)
          EpubChapter(
            title: titles?[i] ?? 'Chapter ${i + 1}',
            contentFileName: 'c$i.xhtml',
            htmlContent: '<body>$body</body>',
          ),
      ],
    );

void main() {
  setUpAll(IcuKit.init);

  late ProviderContainer container;
  late AppDatabase db;
  late InMemoryDocumentStorage storage;
  late EpubReaderController controller;

  EpubReaderState state() => container.read(epubReaderControllerProvider);

  setUp(() async {
    db = AppDatabase.forTesting();
    storage = InMemoryDocumentStorage();
    container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        documentStorageProvider.overrideWithValue(storage),
      ],
    );
    addTearDown(db.close);
    addTearDown(container.dispose);
    controller = container.read(epubReaderControllerProvider.notifier);

    // The tests open books 1 and 2, whose progress needs a row to belong to.
    for (final id in [1, 2]) {
      await db.insertBook(
        BooksCompanion.insert(
          id: Value(id),
          title: 'Book $id',
          storageKey: '$id',
          contentHash: '$id',
        ),
      );
    }
  });

  Future<void> setWpm(int wpm) => container
      .read(settingsControllerProvider.notifier)
      .update(UserSettings(defaultWpm: wpm));

  Future<void> saveProgress({required int chapter, required int word}) =>
      db.saveProgress(
        ReadingProgressCompanion.insert(
          bookId: 1,
          chapterIndex: Value(chapter),
          wordIndex: Value(word),
        ),
      );

  List<String> words() => state().tokenizedWords.map((w) => w.text).toList();

  group('loading', () {
    test('keeps paragraph starts and decodes entities', () async {
      await controller.loadBook(
        book(['<p>Don&#8217;t stop.</p><p>Go&hellip; now</p>']),
        databaseBookId: 1,
      );

      expect(words(), ['Don’t', 'stop.', 'Go…', 'now']);
      expect(
        state().tokenizedWords.map((w) => w.isParagraphStart),
        [false, false, true, false],
      );
    });

    test('splits Chinese text into words', () async {
      await controller.loadBook(book(['<p>我今天很高兴。</p>']), databaseBookId: 1);
      expect(words().length, greaterThan(1));
      expect(words().join(), '我今天很高兴。');
    });

    test('uses the declared language for Latin-script books', () async {
      await controller.loadBook(
        book(['<p>Il dit : « Bonjour ! »</p>'], language: 'fr-FR'),
        databaseBookId: 1,
      );
      expect(words(), ['Il', 'dit :', '« Bonjour ! »']);
    });

    test('a new book does not inherit the previous book position', () async {
      await controller.loadBook(book(['<p>a b c d e f</p>']), databaseBookId: 1);
      await controller.seekToWord(4);
      await controller.loadBook(book(['<p>x y z w v u</p>']), databaseBookId: 2);

      expect(state().currentWordIndex, 0);
      expect(state().databaseBookId, 2);
    });

    test('a slow book does not replace one that was opened later', () async {
      final gate = Completer<void>();
      storage.delays['slow'] = gate.future;
      final slow =
          controller.loadBook(storedBook, storageKey: 'slow', databaseBookId: 1);
      await pumpEventQueue();
      await controller.loadBook(book(['<p>x y z</p>']), databaseBookId: 2);
      gate.complete();
      await slow;

      expect(state().databaseBookId, 2);
      expect(words(), ['x', 'y', 'z']);
    });

    test('a chapter that arrives during playback stops it', () async {
      final gate = Completer<void>();
      storage.delays['slow'] = gate.future;
      final mixed = EpubBook(
        title: 'Mixed',
        author: 'Author',
        chapters: [
          ...book(['<p>a b c d e f</p>']).chapters,
          ...storedBook.chapters,
        ],
      );
      await controller.loadBook(mixed, storageKey: 'slow', databaseBookId: 1);

      final next = controller.nextChapter();
      await pumpEventQueue();
      controller.startReading();
      expect(state().isReading, isTrue);
      gate.complete();
      await next;

      expect(state().currentChapterIndex, 1);
      expect(state().isReading, isFalse);
    });

    test('restores saved progress', () async {
      await saveProgress(chapter: 1, word: 2);
      await controller.loadBook(
        book(['<p>a b c</p>', '<p>d e f g</p>']),
        databaseBookId: 1,
      );
      expect(state().currentChapterIndex, 1);
      expect(state().currentWordIndex, 2);
    });

    test('clamps saved progress that points past the chapter end', () async {
      await saveProgress(chapter: 0, word: 99);
      await controller.loadBook(book(['<p>a b c</p>']), databaseBookId: 1);
      expect(state().currentWordIndex, 2);
    });

    test('falls back to the first chapter when the saved one is gone', () async {
      await saveProgress(chapter: 9, word: 0);
      await controller.loadBook(
        book(['<p>cover</p>', '<p>a b</p>'], titles: ['Cover', 'One']),
        databaseBookId: 1,
      );
      expect(state().currentChapterIndex, 1);
    });

    test('skips the cover on first open', () async {
      await controller.loadBook(
        book(['<p>cover</p>', '<p>a b</p>'], titles: ['Cover', 'One']),
        databaseBookId: 1,
      );
      expect(state().currentChapterIndex, 1);
    });
  });

  group('navigation', () {
    /// Taps until the position no longer changes, and returns every stop.
    Future<List<int>> stops(Future<void> Function() move) async {
      final result = <int>[];
      while (true) {
        final before = state().currentWordIndex;
        await move();
        if (state().currentWordIndex == before) return result;
        result.add(state().currentWordIndex);
      }
    }

    test('back goes to the start of the sentence, then to the one before',
        () async {
      await controller.loadBook(
        book(['<p>One two. Three four five. Six seven.</p>']),
        databaseBookId: 1,
      );
      await controller.seekToWord(4);
      await controller.previousSentence();
      expect(state().currentWordIndex, 2);
      await controller.previousSentence();
      expect(state().currentWordIndex, 0);
      await controller.previousSentence();
      expect(state().currentWordIndex, 0);
    });

    test('back from the last word of a sentence stays in that sentence',
        () async {
      await controller.loadBook(
        book(['<p>One two. Three four.</p>']),
        databaseBookId: 1,
      );
      await controller.seekToWord(3);
      await controller.previousSentence();
      expect(state().currentWordIndex, 2);
    });

    test('forward goes to the next sentence, and at the end to the last word',
        () async {
      await controller.loadBook(
        book(['<p>One two. Three four five. Six seven.</p>']),
        databaseBookId: 1,
      );
      await controller.seekToWord(1);
      expect(await stops(controller.nextSentence), [2, 5, 6]);
    });

    test('sentences end at any end mark, also inside quotes', () async {
      await controller.loadBook(
        book(['<p>“Go now!” Why, then? So… Yes: one; two.</p>']),
        databaseBookId: 1,
      );
      expect(await stops(controller.nextSentence), [2, 4, 5, 7]);
      expect(await stops(controller.previousSentence), [5, 4, 2, 0]);
    });

    test('a paragraph without an end mark is a sentence', () async {
      await controller.loadBook(
        book(['<h1>The Title</h1><p>One two.</p>']),
        databaseBookId: 1,
      );
      expect(await stops(controller.nextSentence), [2, 3]);
      expect(await stops(controller.previousSentence), [2, 0]);
    });

    test('sentences are found in text without spaces', () async {
      await controller.loadBook(
        book(['<p>我今天很高兴。你好吗？</p>']),
        databaseBookId: 1,
      );
      await controller.nextSentence();
      final second = state().currentWordIndex;
      expect(words().take(second).join(), '我今天很高兴。');
    });

    test('moving by sentence does not stop after a title', () async {
      await controller.loadBook(
        book(['<p>He met Mr. Smith. Then he left.</p>']),
        databaseBookId: 1,
      );
      expect(await stops(controller.nextSentence), [4, 6]);
      expect(await stops(controller.previousSentence), [4, 0]);
    });

    test('moving by sentence saves the position', () async {
      await controller.loadBook(
        book(['<p>One two. Three four.</p>']),
        databaseBookId: 1,
      );
      await controller.nextSentence();
      expect((await db.getProgress(1))!.wordIndex, 2);
      await controller.previousSentence();
      expect((await db.getProgress(1))!.wordIndex, 0);
    });

    test('controls do nothing in an empty chapter', () async {
      await controller.loadBook(book(['<img src="a.png"/>']), databaseBookId: 1);
      await controller.previousSentence();
      await controller.nextSentence();
      controller.startReading();
      expect(state().currentWordIndex, 0);
      expect(state().isReading, isFalse);
    });

    test('titles that merely contain "cover" are real chapters', () async {
      await controller.loadBook(
        book(
          ['<p>a</p>', '<p>b</p>', '<p>c</p>'],
          titles: ['The Discovery', 'Undercover', 'Recovery'],
        ),
        databaseBookId: 1,
      );
      expect(state().currentChapterIndex, 0);
      await controller.nextChapter();
      expect(state().currentChapterIndex, 1);
    });

    test('next and previous skip covers, stop at the ends and save', () async {
      await controller.loadBook(
        book(
          ['<p>a</p>', '<p>x</p>', '<p>b</p>'],
          titles: ['One', 'Cover art', 'Two'],
        ),
        databaseBookId: 1,
      );
      await controller.nextChapter();
      expect(state().currentChapterIndex, 2);
      expect((await db.getProgress(1))!.chapterIndex, 2);

      await controller.nextChapter();
      expect(state().currentChapterIndex, 2);

      await controller.previousChapter();
      expect(state().currentChapterIndex, 0);
      await controller.previousChapter();
      expect(state().currentChapterIndex, 0);
    });

    test('jumping to a chapter saves the new position', () async {
      await controller.loadBook(
        book(['<p>a</p>', '<p>b</p>', '<p>c</p>']),
        databaseBookId: 1,
      );
      await controller.seekToChapter(2);
      expect((await db.getProgress(1))!.chapterIndex, 2);

      await controller.seekToChapter(7);
      expect(state().currentChapterIndex, 2);
    });
  });

  group('playback', () {
    // Database work is real and stands still in fake time.
    Future<void> load(WidgetTester tester, String text, {int wpm = 600}) =>
        tester.runAsync(() async {
          await pumpEventQueue();
          await setWpm(wpm);
          await controller.loadBook(book(['<p>$text</p>']), databaseBookId: 1);
        });

    Future<int?> savedWord(WidgetTester tester) => tester
        .runAsync(() async => (await db.getProgress(1))!.wordIndex);

    testWidgets('stops at the end of the chapter and saves', (tester) async {
      await load(tester, 'a b c');
      controller.startReading();
      expect(state().isReading, isTrue);

      await tester.pump(const Duration(milliseconds: 150));
      expect(state().isReading, isTrue);
      await tester.pumpAndSettle(const Duration(milliseconds: 100));
      await tester.pump(const Duration(seconds: 5));

      expect(state().isReading, isFalse);
      expect(state().currentWordIndex, 2);
      expect(await savedWord(tester), 2);
    });

    testWidgets('changing the speed applies while playing', (tester) async {
      await load(tester, 'word ' * 200, wpm: 120);
      Future<int> wordsIn3Seconds() async {
        final start = state().currentWordIndex;
        for (var i = 0; i < 30; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
        return state().currentWordIndex - start;
      }

      controller.startReading();
      final slow = await wordsIn3Seconds();
      await tester.runAsync(() => setWpm(600));
      final fast = await wordsIn3Seconds();
      expect(slow, inInclusiveRange(4, 7));
      expect(fast, greaterThan(slow * 3));
      await tester.runAsync(controller.pauseReading);
    });

    testWidgets('pausing keeps the position and saves it', (tester) async {
      await load(tester, 'word ' * 50);
      controller.startReading();
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      final reached = state().currentWordIndex;
      expect(reached, greaterThan(3));

      // Not awaited inside fake time: pausing also writes to the database.
      await tester.runAsync(controller.pauseReading);
      await tester.pump(const Duration(seconds: 5));
      expect(state().isReading, isFalse);
      expect(state().currentWordIndex, reached);
      expect(await savedWord(tester), reached);
    });
  });

  group('progress', () {
    test('book progress weighs chapters equally', () async {
      await controller.loadBook(
        book(['<p>a b</p>', '<p>a b c d e</p>']),
        databaseBookId: 1,
      );
      expect(state().bookProgress, 0);
      await controller.seekToChapter(1);
      await controller.seekToWord(2);
      expect(state().chapterProgress, 50);
      expect(state().bookProgress, 75);
      await controller.nextChapter();
      expect((await db.getProgress(1))!.percent, 75);
    });

    test('the last word of the last chapter completes the book', () async {
      await controller.loadBook(
        book(['<p>a b</p>', '<p>a b c</p>']),
        databaseBookId: 1,
      );
      await controller.seekToChapter(1, wordIndex: 2);
      expect(state().bookProgress, 100);
      expect((await db.getProgress(1))!.percent, 100);
    });

    test('each book keeps its own progress', () async {
      final content = book(['<p>a b c</p>', '<p>d e f</p>']);
      await controller.loadBook(content, databaseBookId: 1);
      await controller.seekToChapter(1, wordIndex: 1);
      await controller.loadBook(content, databaseBookId: 2);
      await controller.seekToChapter(0, wordIndex: 2);

      await controller.loadBook(content, databaseBookId: 1);
      expect((state().currentChapterIndex, state().currentWordIndex), (1, 1));
      await controller.loadBook(content, databaseBookId: 2);
      expect((state().currentChapterIndex, state().currentWordIndex), (0, 2));
    });

    test('progress is zero without a book', () {
      expect(state().chapterProgress, 0);
      expect(state().bookProgress, 0);
    });
  });
}
