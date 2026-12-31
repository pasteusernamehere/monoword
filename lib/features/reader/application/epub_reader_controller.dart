import 'dart:async';
import 'dart:developer' as developer;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:icu_kit/icu_kit.dart';

import '../../../core/i18n/language_profile.dart';
import '../../../core/models/epub_book.dart';
import '../../../core/models/pause_config.dart';
import '../../../core/services/html_to_text.dart';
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

  /// How far through the current chapter the reader is (0 to 100).
  double get chapterProgress => tokenizedWords.isEmpty
      ? 0
      : (currentWordIndex / tokenizedWords.length * 100).clamp(0, 100);

  /// How far through the book the reader is (0 to 100).
  ///
  /// Counts every chapter as the same length: knowing the real lengths would
  /// mean loading and tokenizing the whole book.
  double get bookProgress {
    final chapters = book?.chapters.length ?? 0;
    if (chapters == 0) return 0;
    return ((currentChapterIndex + chapterProgress / 100) / chapters * 100)
        .clamp(0, 100);
  }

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
    ref.onDispose(() {
      _stopPlayback();
      _timingEngine.dispose();
    });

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

  AppDatabase get _db => ref.read(databaseProvider);
  DocumentStorage get _documentStorage => ref.read(documentStorageProvider);
  ProgressRepository get _progressRepository =>
      ref.read(progressRepositoryProvider);

  StreamSubscription<TimingEvent>? _timingSubscription;
  StreamSubscription<void>? _completionSubscription;

  void _stopPlayback() {
    _timingSubscription?.cancel();
    _completionSubscription?.cancel();
    _timingEngine.stop();
  }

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
    // Start from a clean state: positions left over from the previously opened
    // book must not leak into this one.
    _stopPlayback();
    state = EpubReaderState(
      book: book,
      currentChapterIndex: 0,
      currentWordIndex: 0,
      isReading: false,
      storageKey: storageKey,
      databaseBookId: databaseBookId,
    );

    final saved = databaseBookId == null
        ? null
        : await _progressRepository.loadProgress(databaseBookId);

    // The provider may have been disposed while the query was in flight;
    // writing to `state` afterwards throws under Riverpod 3.
    if (!ref.mounted) return;

    final savedChapter = saved?.chapterIndex ?? 0;
    final chapterExists =
        savedChapter >= 0 && savedChapter < book.chapters.length;
    final startChapter = _firstReadableChapter(
      book,
      from: chapterExists ? savedChapter : 0,
    );

    await _loadChapter(
      startChapter,
      initialWordIndex: startChapter == savedChapter ? saved?.wordIndex : null,
    );
  }

  /// The first chapter at or after [from] that is not a cover page.
  int _firstReadableChapter(EpubBook book, {required int from}) {
    for (int i = from; i < book.chapters.length; i++) {
      if (!_isCoverChapter(book.chapters[i])) return i;
    }
    return from;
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
    final text = htmlToText(htmlContent);

    if (!ref.mounted) return;

    // Tokenize the text so we can display the first word immediately
    final tokens = await _tokenize(text);

    // The provider may have been disposed while content was loading; writing
    // to `state` afterwards throws under Riverpod 3.
    if (!ref.mounted) return;

    state = state.copyWith(
      currentChapterIndex: chapterIndex,
      currentWordIndex:
          tokens.isEmpty ? 0 : (initialWordIndex ?? 0).clamp(0, tokens.length - 1),
      currentText: text,
      tokenizedWords: tokens,
    );
  }

  /// Start reading the current chapter.
  void startReading() {
    final tokens = state.tokenizedWords;
    if (tokens.isEmpty) return;

    // Initialize session tracking
    _sessionStartTime = DateTime.now();
    _wordsInSession = 0;

    // Listen to timing events
    _stopPlayback();
    _completionSubscription =
        _timingEngine.completions.listen((_) => pauseReading());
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
    
    if (!ref.mounted) return;
    await _saveProgress();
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
  Future<void> rewindWords(int count) => _seekBy(-count);

  /// Forward by N words (for fast forward button).
  Future<void> forwardWords(int count) => _seekBy(count);

  Future<void> _seekBy(int offset) async {
    final lastIndex = state.tokenizedWords.length - 1;
    // Image-only chapters have no words to seek through.
    if (lastIndex < 0) return;
    await seekToWord((state.currentWordIndex + offset).clamp(0, lastIndex));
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
    // Match whole titles only, so that chapters such as "The Discovery" or
    // "Undercover" are not mistaken for a cover.
    final title = chapter.title?.trim().toLowerCase() ?? '';
    final fileName = chapter.contentFileName.split('/').last.toLowerCase();

    return _coverTitle.hasMatch(title) ||
        fileName.startsWith('cov') ||
        // Generic wrapper pages used by some converters, e.g. "wrap0000".
        (title.startsWith('wrap') && title.length <= 10);
  }

  static final _coverTitle =
      RegExp(r'^(front |book )?cover( (page|art|image))?$');

  /// Save reading progress to repository.
  Future<void> _saveProgress() async {
    final book = state.book;
    if (book == null) return;

    final bookId = state.databaseBookId;
    if (bookId == null) return;
    await _progressRepository.saveProgress(
      bookId: bookId,
      chapterIndex: state.currentChapterIndex,
      wordIndex: state.currentWordIndex,
    );
  }

  /// The profile used to split [text] into words and time its punctuation.
  ///
  /// The script decides first. Latin-script languages all look alike to the
  /// detector, so there the language declared by the book is used.
  LanguageProfile _profileFor(String text) {
    final detected = LanguageDetector.detect(text);
    final declared = state.book?.language;
    if (detected != LanguageProfiles.english || declared == null) {
      return detected;
    }
    final profile = LanguageProfiles.forLocale(declared);
    return LanguageProfiles.isLatinScript(profile) ? profile : detected;
  }

  Future<List<TokenizedWord>> _tokenize(String text) async {
    final profile = _profileFor(text);
    _timingEngine.languageProfile = profile;
    try {
      if (profile.segmentation == SegmentationStrategy.icuWordBreak) {
        await IcuKit.preloadLocale(profile.locale);
      }
      return MultilingualTokenizer.tokenize(text, profile.locale);
    } catch (e) {
      // Without segmentation data the text is still readable, just split on
      // whitespace instead of word by word.
      developer.log(
        'Word segmentation unavailable for ${profile.locale}',
        name: 'EpubReaderController',
        error: e,
      );
      return WordTokenizer.tokenize(text);
    }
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
