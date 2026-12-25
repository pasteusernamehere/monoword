import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import 'package:rsvp_reader/core/services/timing_engine.dart';
import 'package:rsvp_reader/core/services/word_tokenizer.dart';
import 'package:rsvp_reader/core/platform/document_storage.dart';
import 'package:rsvp_reader/features/epub_import/application/epub_parser_service.dart';
import 'package:rsvp_reader/features/reader/application/epub_reader_controller.dart';
import 'package:rsvp_reader/features/reader/application/progress_repository.dart';

/// Mock document storage for testing.
class MockDocumentStorage implements DocumentStorage {
  final Map<String, Uint8List> _documents = {};

  @override
  Future<String> saveDocument(Uint8List bytes, String filename) async {
    final key = 'test_${DateTime.now().millisecondsSinceEpoch}';
    _documents[key] = bytes;
    return key;
  }

  @override
  Future<Uint8List?> loadDocument(String storageKey) async {
    return _documents[storageKey];
  }

  @override
  Future<void> deleteDocument(String storageKey) async {
    _documents.remove(storageKey);
  }
}

void main() {
  group('EPUB Reading Integration', () {
    test('can parse EPUB and extract readable text', () async {
      // Load test EPUB
      final file = File('test/fixtures/epubs/alice_in_wonderland.epub');
      final bytes = await file.readAsBytes();
      
      final parser = EpubParserService();
      final book = await parser.parse(bytes);
      
      expect(book.title, isNotEmpty);
      expect(book.chapters.length, greaterThan(0));
      
      // Verify we have chapter content
      final firstChapter = book.chapters.first;
      expect(firstChapter.contentFileName, isNotEmpty);
    });

    test('can tokenize EPUB text for RSVP', () async {
      final file = File('test/fixtures/epubs/alice_in_wonderland.epub');
      final bytes = await file.readAsBytes();
      
      final parser = EpubParserService();
      final book = await parser.parse(bytes);
      
      // Get chapter content (HTML)
      final chapter = book.chapters.first;
      if (chapter.htmlContent != null && chapter.htmlContent!.isNotEmpty) {
        // Simple HTML to text conversion
        final String text = chapter.htmlContent!
            .replaceAll(RegExp(r'<[^>]*>'), ' ')
            .replaceAll(RegExp(r'\s+'), ' ')
            .trim();
        
        // Tokenize (static method)
        final tokens = WordTokenizer.tokenize(text);
        
        expect(tokens.length, greaterThan(0));
        expect(tokens.first.text, isNotEmpty);
      }
    });

    test('timing engine can process tokenized words', () async {
      // Create simple test text
      const text = 'This is a test of the RSVP reading system.';
      
      final tokens = WordTokenizer.tokenize(text);
      
      // Tokenizer preserves punctuation with words, so "system." is one token
      expect(tokens.length, greaterThanOrEqualTo(8));
      
      final timingEngine = TimingEngine(wpm: 300);
      final events = <TimingEvent>[];
      
      // Listen to timing events
      final subscription = timingEngine.eventStream.listen((event) {
        events.add(event);
      });
      
      // Start with pre-tokenized words
      timingEngine.startWithTokenizedWords(words: tokens);
      
      // Wait a bit for some events
      await Future.delayed(const Duration(milliseconds: 500));
      
      // Stop and cleanup
      timingEngine.stop();
      await subscription.cancel();
      
      // Should have received some word events
      expect(events.length, greaterThan(0));
      expect(events.first.wordIndex, equals(0));
    });

    test('EpubReaderController can manage reading state', () async {
      final file = File('test/fixtures/epubs/alice_in_wonderland.epub');
      final bytes = await file.readAsBytes();
      
      final parser = EpubParserService();
      final book = await parser.parse(bytes);
      
      final controller = EpubReaderController(
        parserService: parser,
        timingEngine: TimingEngine(wpm: 300),
        progressRepository: ProgressRepository.inMemory(),
        documentStorage: MockDocumentStorage(),
      );
      
      // Load the book
      await controller.loadBook(book);
      
      expect(controller.state.book, isNotNull);
      expect(controller.state.currentChapterIndex, equals(0));
      expect(controller.state.isReading, isFalse);
      
      // Start reading
      controller.startReading();
      expect(controller.state.isReading, isTrue);
      
      // Pause
      controller.pauseReading();
      expect(controller.state.isReading, isFalse);
      
      controller.dispose();
    });

    test('progress repository saves and loads reading position', () async {
      final repo = ProgressRepository.inMemory();
      
      // Save progress
      await repo.saveProgress(
        bookId: 1,
        chapterIndex: 2,
        wordIndex: 150,
      );
      
      // Load it back
      final progress = await repo.loadProgress(1);
      
      expect(progress, isNotNull);
      expect(progress!.chapterIndex, equals(2));
      expect(progress.wordIndex, equals(150));
    });
  });
}
