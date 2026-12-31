import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:icu_kit/icu_kit.dart';
import 'package:monoword/core/models/epub_book.dart';
import 'package:monoword/core/platform/providers.dart';
import 'package:monoword/core/storage/database.dart';
import 'package:monoword/core/storage/database_provider.dart';
import 'package:monoword/features/reader/application/epub_reader_controller.dart';
import 'package:monoword/features/reader/application/progress_repository.dart';

import '../mocks/in_memory_document_storage.dart';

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
  late ProgressRepository progress;
  late EpubReaderController controller;

  EpubReaderState state() => container.read(epubReaderControllerProvider);

  setUp(() {
    progress = ProgressRepository.inMemory();
    final db = AppDatabase.forTesting();
    container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        documentStorageProvider.overrideWithValue(InMemoryDocumentStorage()),
        progressRepositoryProvider.overrideWithValue(progress),
      ],
    );
    addTearDown(db.close);
    addTearDown(container.dispose);
    controller = container.read(epubReaderControllerProvider.notifier);
  });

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

    test('restores saved progress', () async {
      await progress.saveProgress(bookId: 1, chapterIndex: 1, wordIndex: 2);
      await controller.loadBook(
        book(['<p>a b c</p>', '<p>d e f g</p>']),
        databaseBookId: 1,
      );
      expect(state().currentChapterIndex, 1);
      expect(state().currentWordIndex, 2);
    });

    test('clamps saved progress that points past the chapter end', () async {
      await progress.saveProgress(bookId: 1, chapterIndex: 0, wordIndex: 99);
      await controller.loadBook(book(['<p>a b c</p>']), databaseBookId: 1);
      expect(state().currentWordIndex, 2);
    });

    test('falls back to the first chapter when the saved one is gone', () async {
      await progress.saveProgress(bookId: 1, chapterIndex: 9, wordIndex: 0);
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
    test('rewind and forward clamp to the chapter', () async {
      await controller.loadBook(book(['<p>a b c d</p>']), databaseBookId: 1);
      await controller.forwardWords(2);
      expect(state().currentWordIndex, 2);
      await controller.forwardWords(50);
      expect(state().currentWordIndex, 3);
      await controller.rewindWords(50);
      expect(state().currentWordIndex, 0);
    });

    test('controls do nothing in an empty chapter', () async {
      await controller.loadBook(book(['<img src="a.png"/>']), databaseBookId: 1);
      await controller.rewindWords(3);
      await controller.forwardWords(3);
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
      expect((await progress.loadProgress(1))!.chapterIndex, 2);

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
      expect((await progress.loadProgress(1))!.chapterIndex, 2);

      await controller.seekToChapter(7);
      expect(state().currentChapterIndex, 2);
    });
  });

  group('playback', () {
    testWidgets('stops at the end of the chapter and saves', (tester) async {
      await controller.loadBook(book(['<p>a b c</p>']), databaseBookId: 1);
      controller.setWpm(600);
      controller.startReading();
      expect(state().isReading, isTrue);

      await tester.pump(const Duration(milliseconds: 150));
      expect(state().isReading, isTrue);
      await tester.pumpAndSettle(const Duration(milliseconds: 100));
      await tester.pump(const Duration(seconds: 5));

      expect(state().isReading, isFalse);
      expect(state().currentWordIndex, 2);
      expect((await progress.loadProgress(1))!.wordIndex, 2);
    });

    testWidgets('pausing keeps the position and saves it', (tester) async {
      await controller.loadBook(
        book(['<p>${List.filled(50, 'word').join(' ')}</p>']),
        databaseBookId: 1,
      );
      controller.setWpm(600);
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
      expect((await progress.loadProgress(1))!.wordIndex, reached);
    });
  });

  group('progress', () {
    test('book progress weighs chapters equally', () async {
      await controller.loadBook(
        book(['<p>a b</p>', '<p>a b c d</p>']),
        databaseBookId: 1,
      );
      expect(state().bookProgress, 0);
      await controller.seekToChapter(1);
      await controller.seekToWord(2);
      expect(state().chapterProgress, 50);
      expect(state().bookProgress, 75);
    });

    test('progress is zero without a book', () {
      expect(state().chapterProgress, 0);
      expect(state().bookProgress, 0);
    });
  });
}
