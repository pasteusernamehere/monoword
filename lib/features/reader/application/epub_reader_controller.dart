import 'dart:async';
import 'dart:developer' as developer;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/epub_book.dart';
import '../../../core/models/pause_config.dart';
import '../../../core/services/timing_engine.dart';
import '../../../core/services/word_tokenizer.dart';
import '../../epub_import/application/epub_parser_service.dart';
import '../../settings/application/settings_controller.dart';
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
class EpubReaderController extends Notifier<EpubReaderState> {
  @override
  EpubReaderState build() {
    // Cancel the timing subscription when this provider is disposed.
    ref.onDispose(() => _timingSubscription?.cancel());

    return const EpubReaderState(
      book: null,
      currentChapterIndex: 0,
      currentWordIndex: 0,
      isReading: false,
    );
  }

  final EpubParserService parserService = EpubParserService();

  // The engine starts from the app's default WPM and pause config. The reader
  // screen pushes the user's real settings in on its first build (see
  // setWpm / setPauseConfig), so these initial values are never used for
  // playback. Settings are deliberately not watched here: watching
  // settingsControllerProvider would rebuild this provider - its state loads
  // asynchronously from the database - and wipe any loaded book, leaving the
  // reader stuck on its spinner.
  late final TimingEngine _timingEngine = TimingEngine(
    wpm: UserSettings().defaultWpm,
    pauseConfig: PauseConfig.defaultConfig(),
  );

  AppDatabase get _db => ref.watch(databaseProvider);
  DocumentStorage get _documentStorage => ref.watch(documentStorageProvider);
  ProgressRepository get _progressRepository =>
      ref.watch(progressRepositoryProvider);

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

    // The provider may have been disposed while the query was in flight;
    // writing to `state` afterwards throws under Riverpod 3.
    if (!ref.mounted) return;

    if (savedProgress != null) {
      // Validate that the saved chapter index is still valid and not front matter
      int restoredChapterIndex = savedProgress.chapterIndex;
      
      // Check if the chapter exists and is not front matter
      if (restoredChapterIndex >= 0 && restoredChapterIndex < book.chapters.length) {
        final chapter = book.chapters[restoredChapterIndex];
        if (_isFrontMatterChapter(chapter)) {
          // If it's front matter, find the next non-front-matter chapter
          for (int i = restoredChapterIndex + 1; i < book.chapters.length; i++) {
            if (!_isFrontMatterChapter(book.chapters[i])) {
              restoredChapterIndex = i;
              break;
            }
          }
        }
      } else {
        // Invalid index, find first non-front-matter chapter
        for (int i = 0; i < book.chapters.length; i++) {
          if (!_isFrontMatterChapter(book.chapters[i])) {
            restoredChapterIndex = i;
            break;
          }
        }
      }
      
      state = state.copyWith(
        currentChapterIndex: restoredChapterIndex,
        currentWordIndex: savedProgress.wordIndex,
      );
    } else {
      // No saved progress - find first non-cover, non-front-matter chapter
      // Skip cover, table of contents, and other front matter
      int startIndex = 0;
      for (int i = 0; i < book.chapters.length; i++) {
        final chapter = book.chapters[i];
        if (!_isFrontMatterChapter(chapter)) {
          startIndex = i;
          break;
        }
      }
      state = state.copyWith(currentChapterIndex: startIndex);
    }

    // Load the first chapter, preserving the restored word index
    await _loadChapter(state.currentChapterIndex, initialWordIndex: state.currentWordIndex);
  }

  /// Load a specific chapter and prepare it for RSVP reading.
  Future<void> _loadChapter(int chapterIndex, {int? initialWordIndex}) async {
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
        developer.log('Error loading chapter content: $e', name: 'EpubReaderController');
      }
    }

    // Convert HTML to plain text
    final text = _htmlToText(htmlContent);

    // The provider may have been disposed while content was loading; writing
    // to `state` afterwards throws under Riverpod 3.
    if (!ref.mounted) return;

    // Tokenize the text so we can display the first word immediately
    final tokens = WordTokenizer.tokenize(text);

    state = state.copyWith(
      currentChapterIndex: chapterIndex,
      currentWordIndex: initialWordIndex ?? 0,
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

    // Start timing engine from the current word index (resume support)
    _timingEngine.startWithTokenizedWordsFromIndex(
      words: tokens,
      startIndex: state.currentWordIndex,
    );
    state = state.copyWith(isReading: true);
  }

  /// Pause reading.
  Future<void> pauseReading() async {
    _timingEngine.pause();
    state = state.copyWith(isReading: false);
    await _saveProgress();
    await _recordSessionIfComplete();
  }

  /// Seek to a specific chapter (for chapter selector navigation).
  Future<void> seekToChapter(int chapterIndex) async {
    if (chapterIndex < 0 || chapterIndex >= (state.book?.chapters.length ?? 0)) {
      return;
    }
    
    // Pause current reading if active
    if (state.isReading) {
      await pauseReading();
    }
    
    // Load the new chapter
    await _loadChapter(chapterIndex);
    
    // Update state to reflect the new chapter
    state = state.copyWith(
      currentChapterIndex: chapterIndex,
      currentWordIndex: 0,
      isReading: false,
    );
  }

  /// Seek to a specific word index (for progress bar tap-to-seek).
  Future<void> seekToWord(int wordIndex) async {
    if (wordIndex < 0 || wordIndex >= state.tokenizedWords.length) {
      return;
    }
    
    // Pause current reading if active
    if (state.isReading) {
      await pauseReading();
    }
    
    // Update the timing engine to start from this word
    _timingEngine.seekToWord(wordIndex);
    
    // Update state
    state = state.copyWith(currentWordIndex: wordIndex);
  }

  /// Rewind by N words (for rewind button).
  Future<void> rewindWords(int count) async {
    final targetIndex = (state.currentWordIndex - count).clamp(0, state.tokenizedWords.length - 1);
    await seekToWord(targetIndex);
  }

  /// Forward by N words (for fast forward button).
  Future<void> forwardWords(int count) async {
    final targetIndex = (state.currentWordIndex + count).clamp(0, state.tokenizedWords.length - 1);
    await seekToWord(targetIndex);
  }

  /// Update the words-per-minute rate of the timing engine.
  ///
  /// Takes effect at the next word boundary.
  void setWpm(int newWpm) {
    _timingEngine.setWpm(newWpm);
  }

  /// Update the punctuation pause configuration of the timing engine.
  ///
  /// Takes effect at the next word boundary, so multiplier slider changes
  /// apply mid-session without restarting playback.
  void setPauseConfig(PauseConfig config) {
    _timingEngine.setPauseConfig(config);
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
    await pauseReading();
    final book = state.book;
    if (book == null) return;

    // Find next non-cover chapter
    int nextIndex = state.currentChapterIndex + 1;
    while (nextIndex < book.chapters.length && _isCoverChapter(book.chapters[nextIndex])) {
      nextIndex++;
    }
    
    if (nextIndex < book.chapters.length) {
      await _loadChapter(nextIndex);
      // Save progress after navigating to ensure it's persisted
      await _saveProgress();
    }
  }

  /// Navigate to the previous chapter.
  Future<void> previousChapter() async {
    await pauseReading();
    final book = state.book;
    if (book == null) return;

    // Find previous non-cover chapter
    int prevIndex = state.currentChapterIndex - 1;
    while (prevIndex >= 0 && _isCoverChapter(book.chapters[prevIndex])) {
      prevIndex--;
    }
    
    if (prevIndex >= 0) {
      await _loadChapter(prevIndex);
      // Save progress after navigating to ensure it's persisted
      await _saveProgress();
    }
  }

  /// Check if a chapter is a cover page.
  bool _isCoverChapter(EpubChapter chapter) {
    final title = chapter.title?.toLowerCase() ?? '';
    final fileName = chapter.contentFileName.toLowerCase();
    
    // Check for explicit cover indicators
    if (title.contains('cover') || 
        title == 'cover' ||
        title.contains('front cover') ||
        fileName.contains('cov')) {
      return true;
    }
    
    // Check for generic wrapper pages (often used for covers)
    // Examples: "wrap0000", "wrap_001", etc.
    if (title.startsWith('wrap') && title.length <= 10) {
      return true;
    }
    
    return false;
  }

  /// Check if a chapter is front matter that should be skipped on initial load.
  /// 
  /// Only skips the cover page, not the table of contents or other front matter.
  /// Users expect to see the TOC after the cover art page.
  bool _isFrontMatterChapter(EpubChapter chapter) {
    // Only skip the actual cover page
    return _isCoverChapter(chapter);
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

  /// Calculate percentage complete for current chapter (0.0 to 100.0)
  double calculateChapterProgress(EpubReaderState state) {
    if (state.tokenizedWords.isEmpty) return 0.0;
    final progress = (state.currentWordIndex / state.tokenizedWords.length) * 100;
    return progress.clamp(0.0, 100.0);
  }

  /// Calculate percentage complete for entire book (0.0 to 100.0)
  Future<double> calculateBookProgress(EpubReaderState state) async {
    final book = state.book;
    if (book == null || book.chapters.isEmpty) return 0.0;

    // Calculate total words in book by processing each chapter
    int totalWordsInBook = 0;
    int wordsCompletedBeforeCurrentChapter = 0;

    for (int i = 0; i < book.chapters.length; i++) {
      final chapter = book.chapters[i];

      // If content is loaded, use tokenized word count
      if (chapter.htmlContent != null && chapter.htmlContent!.isNotEmpty) {
        final text = _htmlToText(chapter.htmlContent!);
        final tokens = WordTokenizer.tokenize(text);

        if (i < state.currentChapterIndex) {
          wordsCompletedBeforeCurrentChapter += tokens.length;
          totalWordsInBook += tokens.length;
        } else if (i == state.currentChapterIndex) {
          // Add current chapter's completed words to both numerator and denominator
          totalWordsInBook += tokens.length;
          final currentChapterProgress = calculateChapterProgress(state);
          wordsCompletedBeforeCurrentChapter +=
              ((currentChapterProgress / 100) * tokens.length).round();
        } else {
          totalWordsInBook += tokens.length;
        }
      } else {
        // Content not loaded - load it lazily
        try {
          final key = state.storageKey ?? book.title;
          final epubBytes = await _documentStorage.loadDocument(key);
          if (epubBytes != null) {
            final htmlContent = await parserService.loadChapterContent(
              epubBytes,
              chapter.contentFileName,
            );

            if (htmlContent != null && htmlContent.isNotEmpty) {
              final text = _htmlToText(htmlContent);
              final tokens = WordTokenizer.tokenize(text);

              if (i < state.currentChapterIndex) {
                wordsCompletedBeforeCurrentChapter += tokens.length;
                totalWordsInBook += tokens.length;
              } else if (i == state.currentChapterIndex) {
                totalWordsInBook += tokens.length;
                final currentChapterProgress = calculateChapterProgress(state);
                wordsCompletedBeforeCurrentChapter +=
                    ((currentChapterProgress / 100) * tokens.length).round();
              } else {
                totalWordsInBook += tokens.length;
              }
            }
          }
        } catch (e) {
          // If loading fails, skip this chapter in calculation
          developer.log('Error loading chapter for progress calc: $e',
              name: 'EpubReaderController');
        }
      }
    }

    if (totalWordsInBook == 0) return 0.0;

    final progress = (wordsCompletedBeforeCurrentChapter / totalWordsInBook) * 100;
    return progress.clamp(0.0, 100.0);
  }
}

/// Provider for the EPUB reader controller.
final epubReaderControllerProvider =
    NotifierProvider<EpubReaderController, EpubReaderState>(
        EpubReaderController.new);

/// Provider for accessing the progress repository directly.
final progressRepositoryProvider = Provider<ProgressRepository>((ref) {
  final db = ref.watch(databaseProvider);
  return DatabaseProgressRepository(db);
});
