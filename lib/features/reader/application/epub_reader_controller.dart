import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/epub_book.dart';
import '../../../core/services/timing_engine.dart';
import '../../../core/services/word_tokenizer.dart';
import '../../epub_import/application/epub_parser_service.dart';
import 'progress_repository.dart';
import '../../../core/storage/database.dart';
import '../../../core/storage/database_provider.dart';
import '../../../core/platform/document_storage.dart';
import '../../../core/platform/providers.dart';

/// State for the EPUB reader controller.
class EpubReaderState {
  const EpubReaderState({
    required this.book,
    required this.currentChapterIndex,
    required this.currentWordIndex,
    required this.isReading,
    this.currentText = '',
    this.storageKey,
    this.databaseBookId,
    this.tokenizedWords = const [],
  });

  final EpubBook? book;
  final int currentChapterIndex;
  final int currentWordIndex;
  final bool isReading;
  final String currentText;
  
  /// Storage key for loading EPUB bytes (needed for lazy chapter loading)
  final String? storageKey;

  /// The actual database row ID of the book (used for progress, bookmarks, sessions).
  final int? databaseBookId;

  /// Tokenized words for the current chapter (matches timing engine's word list).
  final List<TokenizedWord> tokenizedWords;

  EpubReaderState copyWith({
    EpubBook? book,
    int? currentChapterIndex,
    int? currentWordIndex,
    bool? isReading,
    String? currentText,
    String? storageKey,
    int? databaseBookId,
    List<TokenizedWord>? tokenizedWords,
  }) {
    return EpubReaderState(
      book: book ?? this.book,
      currentChapterIndex: currentChapterIndex ?? this.currentChapterIndex,
      currentWordIndex: currentWordIndex ?? this.currentWordIndex,
      isReading: isReading ?? this.isReading,
      currentText: currentText ?? this.currentText,
      storageKey: storageKey ?? this.storageKey,
      databaseBookId: databaseBookId ?? this.databaseBookId,
      tokenizedWords: tokenizedWords ?? this.tokenizedWords,
    );
  }
}

/// Controller for reading EPUB content in RSVP mode.
///
/// Manages the flow: EPUB → HTML → text → tokenize → timing engine → display
class EpubReaderController extends StateNotifier<EpubReaderState> {
  EpubReaderController({
    required this.parserService,
    required this._timingEngine,
    required this._progressRepository,
    required this._documentStorage,
    required this._db,
  }) : super(
         const EpubReaderState(
           book: null,
           currentChapterIndex: 0,
           currentWordIndex: 0,
           isReading: false,
         ),
       );

  final EpubParserService parserService;
  final TimingEngine _timingEngine;
  final ProgressRepository _progressRepository;
  final DocumentStorage _documentStorage;
  final AppDatabase _db;

  StreamSubscription<TimingEvent>? _timingSubscription;

  // Statistics tracking
  DateTime? _sessionStartTime;
  int _wordsInSession = 0;

  /// Load a book and prepare it for reading.
  ///
  /// [storageKey] is the key under which the EPUB bytes are stored in
  /// [DocumentStorage]; it is required for lazy chapter content loading.
  /// [databaseBookId] is the actual database row ID used for progress,
  /// bookmarks, and session tracking.
  Future<void> loadBook(
    EpubBook book, {
    String? storageKey,
    int? databaseBookId,
  }) async {
    state = state.copyWith(
      book: book,
      currentChapterIndex: 0,
      storageKey: storageKey,
      databaseBookId: databaseBookId,
    );

    // Restore progress using the real database book ID when available.
    final bookId = databaseBookId ?? book.title.hashCode;
    final savedProgress = await _progressRepository.loadProgress(bookId);
    if (savedProgress != null) {
      state = state.copyWith(
        currentChapterIndex: savedProgress.chapterIndex,
        currentWordIndex: savedProgress.wordIndex,
      );
    } else {
      // No saved progress - find the first chapter with substantial content
      // (skip cover pages, title pages, etc.)
      final startIndex = await _findFirstSubstantialChapter(book);
      state = state.copyWith(currentChapterIndex: startIndex);
    }

    // Load the first chapter
    await _loadChapter(state.currentChapterIndex);
  }

  /// Find the first chapter with substantial narrative content.
  ///
  /// This skips cover pages, title pages, tables of contents, and other
  /// front matter that typically don't contain actual story content.
  Future<int> _findFirstSubstantialChapter(EpubBook book) async {
    for (int i = 0; i < book.chapters.length; i++) {
      final chapter = book.chapters[i];
      
      // Skip chapters with obvious front matter titles
      final title = chapter.title?.toLowerCase() ?? '';
      if (title.contains('table of contents') || 
          title.contains('contents') ||
          title.contains('cover') ||
          title.contains('title page') ||
          title.contains('copyright') ||
          title.contains('dedication') ||
          title.contains('acknowledgments') ||
          title.contains('foreword') ||
          title.contains('preface') ||
          title.contains('introduction') && title.length < 30) {
        continue;
      }
      
      // Try to load the chapter content
      String htmlContent = chapter.htmlContent ?? '';
      
      if (htmlContent.isEmpty && chapter.contentFileName.isNotEmpty) {
        try {
          final key = state.storageKey ?? book.title;
          final epubBytes = await _documentStorage.loadDocument(key);
          if (epubBytes != null) {
            htmlContent =
                await parserService.loadChapterContent(
                  epubBytes,
                  chapter.contentFileName,
                ) ??
                '';
          }
        } catch (e) {
          // If loading fails, skip this chapter
          continue;
        }
      }
      
      // Convert to text and count words
      final text = _htmlToText(htmlContent);
      final wordCount = text.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).length;
      
      // Require more words for actual content (not just front matter)
      // Actual chapters typically have 500+ words
      if (wordCount > 200) {
        return i;
      }
    }
    
    // If no substantial chapter found, default to chapter 0
    return 0;
  }

  /// Load a specific chapter and prepare it for RSVP reading.
  Future<void> _loadChapter(int chapterIndex) async {
    final book = state.book;
    if (book == null || chapterIndex >= book.chapters.length) return;

    final chapter = book.chapters[chapterIndex];

    // Load HTML content from the chapter
    String htmlContent = chapter.htmlContent ?? '';

    // If content is not already loaded, load it from document storage
    if (htmlContent.isEmpty && chapter.contentFileName.isNotEmpty) {
      try {
        final key = state.storageKey ?? book.title;
        final epubBytes = await _documentStorage.loadDocument(key);
        if (epubBytes != null) {
          htmlContent =
              await parserService.loadChapterContent(
                epubBytes,
                chapter.contentFileName,
              ) ??
              '';
        }
      } catch (e) {
        // If loading fails, continue with empty content
        // ignore: avoid_print
        print('Error loading chapter content: $e');
      }
    }

    // Convert HTML to plain text
    final text = _htmlToText(htmlContent);

    // Tokenize the text so we can display the first word immediately
    final tokens = WordTokenizer.tokenize(text);

    state = state.copyWith(
      currentChapterIndex: chapterIndex,
      currentWordIndex: 0,
      currentText: text,
      tokenizedWords: tokens,
    );
  }

  /// Start reading the current chapter.
  void startReading() {
    if (state.currentText.isEmpty) return;

    // Initialize session tracking
    _sessionStartTime = DateTime.now();
    _wordsInSession = 0;

    // Tokenize the text (static method)
    final tokens = WordTokenizer.tokenize(state.currentText);
    if (tokens.isEmpty) return;

    // Store tokenized words in state so UI can display them correctly
    state = state.copyWith(tokenizedWords: tokens);

    // Listen to timing events
    _timingSubscription?.cancel();
    _timingSubscription = _timingEngine.eventStream.listen((event) {
      _wordsInSession++;

      state = state.copyWith(
        currentWordIndex: event.wordIndex,
        isReading: true,
      );

      // Save progress periodically (every 10 words)
      if (event.wordIndex % 10 == 0) {
        _saveProgress();
      }
    });

    // Start timing engine with pre-tokenized words
    _timingEngine.startWithTokenizedWords(words: tokens);
    state = state.copyWith(isReading: true);
  }

  /// Pause reading.
  void pauseReading() {
    _timingEngine.pause();
    state = state.copyWith(isReading: false);
    _saveProgress();
    _recordSessionIfComplete();
  }

  /// Update the words-per-minute rate of the timing engine.
  ///
  /// Takes effect at the next word boundary.
  void setWpm(int newWpm) {
    _timingEngine.setWpm(newWpm);
  }

  /// Record a reading session if one was in progress.
  Future<void> _recordSessionIfComplete() async {
    if (_sessionStartTime == null || _wordsInSession == 0) return;

    final book = state.book;
    if (book == null) return;

    // Record the session to the database when we have a real book ID.
    final bookId = state.databaseBookId;
    if (bookId != null) {
      final endTime = DateTime.now();
      final durationMinutes =
          endTime.difference(_sessionStartTime!).inMilliseconds / 1000 / 60;
      final averageWpm = durationMinutes > 0
          ? _wordsInSession / durationMinutes
          : 0.0;

      await _db.recordSession(
        ReadingSessionsCompanion.insert(
          bookId: bookId,
          startTime: _sessionStartTime!,
          endTime: endTime,
          wordsPresented: _wordsInSession,
          averageWpm: averageWpm,
        ),
      );
    }

    // Reset the tracking
    _sessionStartTime = null;
    _wordsInSession = 0;
  }

  /// Resume reading from current position.
  void resumeReading() {
    _timingEngine.resume();
    state = state.copyWith(isReading: true);
  }

  /// Navigate to the next chapter.
  Future<void> nextChapter() async {
    pauseReading();
    final book = state.book;
    if (book == null) return;

    if (state.currentChapterIndex < book.chapters.length - 1) {
      await _loadChapter(state.currentChapterIndex + 1);
    }
  }

  /// Navigate to the previous chapter.
  Future<void> previousChapter() async {
    pauseReading();

    if (state.currentChapterIndex > 0) {
      await _loadChapter(state.currentChapterIndex - 1);
    }
  }

  /// Skip forward within current chapter.
  void skipForward({int words = 10}) {
    final newIndex = (state.currentWordIndex + words).clamp(
      0,
      state.currentText.length,
    );
    state = state.copyWith(currentWordIndex: newIndex);
  }

  /// Skip backward within current chapter.
  void skipBackward({int words = 10}) {
    final newIndex = (state.currentWordIndex - words).clamp(
      0,
      state.currentText.length,
    );
    state = state.copyWith(currentWordIndex: newIndex);
  }

  /// Save reading progress to repository.
  Future<void> _saveProgress() async {
    final book = state.book;
    if (book == null) return;

    // Use the real database book ID when available.
    final bookId = state.databaseBookId ?? book.title.hashCode;
    await _progressRepository.saveProgress(
      bookId: bookId,
      chapterIndex: state.currentChapterIndex,
      wordIndex: state.currentWordIndex,
    );
  }

  /// Convert HTML to plain text, preserving paragraph boundaries.
  ///
  /// Simple implementation - strips tags and normalizes whitespace.
  String _htmlToText(String html) {
    if (html.isEmpty) return '';

    String text = html;

    // Remove <head> section entirely (contains <title>, <meta>, etc.)
    // This prevents duplicate titles from appearing in the output
    text = text.replaceAll(RegExp(r'<head[^>]*>.*?</head>', dotAll: true), ' ');

    // Remove HTML tags
    text = text.replaceAll(RegExp(r'<[^>]*>'), ' ');

    // Decode common HTML entities
    text = text
        .replaceAll('&nbsp;', ' ')
        .replaceAll('&amp;', '&')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&quot;', '"')
        .replaceAll('&#39;', "'");

    // Normalize whitespace
    text = text.replaceAll(RegExp(r'\s+'), ' ').trim();

    return text;
  }

  @override
  void dispose() {
    _timingSubscription?.cancel();
    super.dispose();
  }
}

/// Provider for the EPUB reader controller.
final epubReaderControllerProvider =
    StateNotifierProvider<EpubReaderController, EpubReaderState>((ref) {
      final db = ref.watch(databaseProvider);
      final documentStorage = ref.watch(documentStorageProvider);

      return EpubReaderController(
        parserService: EpubParserService(),
        timingEngine: TimingEngine(wpm: 300),
        progressRepository: DatabaseProgressRepository(db),
        documentStorage: documentStorage,
        db: db,
      );
    });
