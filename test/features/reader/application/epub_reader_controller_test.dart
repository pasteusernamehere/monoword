import 'package:flutter_test/flutter_test.dart';
import 'package:monoword/core/models/epub_book.dart';
import 'package:monoword/core/services/word_tokenizer.dart';
import 'package:monoword/features/reader/application/epub_reader_controller.dart';

void main() {
  group('EpubReaderController progress calculations', () {
    test('calculateChapterProgress returns correct percentage', () {
      // Setup controller with known state
      final controller = EpubReaderController();

      // Create mock state with 100 words, at word 25
      final state = EpubReaderState(
        book: null,
        currentChapterIndex: 0,
        currentWordIndex: 25,
        isReading: false,
        tokenizedWords: List.generate(100, (i) => TokenizedWord(text: 'word$i', wordIndex: i)),
      );

      // Calculate expected percentage
      expect(controller.calculateChapterProgress(state), equals(25.0));
    });

    test('calculateChapterProgress handles empty tokenizedWords', () {
      final controller = EpubReaderController();

      final state = EpubReaderState(
        book: null,
        currentChapterIndex: 0,
        currentWordIndex: 0,
        isReading: false,
        tokenizedWords: [],
      );

      expect(controller.calculateChapterProgress(state), equals(0.0));
    });

    test('calculateChapterProgress clamps to 100%', () {
      final controller = EpubReaderController();

      final state = EpubReaderState(
        book: null,
        currentChapterIndex: 0,
        currentWordIndex: 150, // Beyond the end
        isReading: false,
        tokenizedWords: List.generate(100, (i) => TokenizedWord(text: 'word$i', wordIndex: i)),
      );

      expect(controller.calculateChapterProgress(state), equals(100.0));
    });

    test('calculateBookProgress returns correct percentage', () async {
      final controller = EpubReaderController();

      // Create mock book with 3 chapters of known sizes
      final chapters = [
        EpubChapter(
          title: 'Ch1',
          contentFileName: 'ch1.html',
          htmlContent: '<p>${List.generate(100, (i) => "word$i").join(" ")}</p>',
        ),
        EpubChapter(
          title: 'Ch2',
          contentFileName: 'ch2.html',
          htmlContent: '<p>${List.generate(200, (i) => "word$i").join(" ")}</p>',
        ),
        EpubChapter(
          title: 'Ch3',
          contentFileName: 'ch3.html',
          htmlContent: '<p>${List.generate(150, (i) => "word$i").join(" ")}</p>',
        ),
      ];

      final book = EpubBook(
        title: 'Test Book',
        author: 'Test Author',
        chapters: chapters,
      );

      // State at chapter 1 (index 1), word 50 out of 200 in that chapter
      final state = EpubReaderState(
        book: book,
        currentChapterIndex: 1,
        currentWordIndex: 50,
        isReading: false,
        tokenizedWords: List.generate(200, (i) => TokenizedWord(text: 'word$i', wordIndex: i)),
      );

      // Expected: (100 + 50) / 450 * 100 = 33.33%
      final progress = await controller.calculateBookProgress(state);
      expect(progress, closeTo(33.33, 0.1));
    });

    test('calculateBookProgress handles empty book', () async {
      final controller = EpubReaderController();

      final state = EpubReaderState(
        book: null,
        currentChapterIndex: 0,
        currentWordIndex: 0,
        isReading: false,
        tokenizedWords: [],
      );

      final progress = await controller.calculateBookProgress(state);
      expect(progress, equals(0.0));
    });

    test('calculateBookProgress handles book with no chapters', () async {
      final controller = EpubReaderController();

      final book = EpubBook(
        title: 'Empty Book',
        author: 'Test Author',
        chapters: [],
      );

      final state = EpubReaderState(
        book: book,
        currentChapterIndex: 0,
        currentWordIndex: 0,
        isReading: false,
        tokenizedWords: [],
      );

      final progress = await controller.calculateBookProgress(state);
      expect(progress, equals(0.0));
    });
  });
}
