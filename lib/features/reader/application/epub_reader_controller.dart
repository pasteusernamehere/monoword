import 'dart:developer' as developer;
import 'dart:ui' show TextDirection;

import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/i18n/language_detector.dart';
import '../../../core/models/epub_book.dart';
import '../../../core/models/tokenized_word.dart';
import '../../../core/services/html_to_text.dart';
import '../../../core/services/timing_engine.dart';
import '../../../core/services/word_tokenizer.dart';
import '../../epub_import/application/epub_parser_service.dart';
import '../../settings/application/settings_controller.dart';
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
    this.textDirection = TextDirection.ltr,
    this.storageKey,
    this.databaseBookId,
    this.tokenizedWords = const [],
  });

  final EpubBook? book;
  final int currentChapterIndex;
  final int currentWordIndex;
  final bool isReading;

  /// The direction in which the current chapter's language is written.
  final TextDirection textDirection;

  /// Storage key for loading EPUB bytes (needed for lazy chapter loading)
  final String? storageKey;

  /// The actual database row ID of the book (used for progress and bookmarks).
  final int? databaseBookId;

  /// The words of the current chapter.
  final List<TokenizedWord> tokenizedWords;

  /// The next chapter that is not a cover page, or null at the end.
  int? get nextChapterIndex => _readableChapter(currentChapterIndex, 1);

  /// The previous chapter that is not a cover page, or null at the start.
  int? get previousChapterIndex => _readableChapter(currentChapterIndex, -1);

  int? _readableChapter(int from, int step) {
    final chapters = book?.chapters ?? const [];
    for (var i = from + step; i >= 0 && i < chapters.length; i += step) {
      if (!chapters[i].isCover) return i;
    }
    return null;
  }

  /// The word on screen, or an empty string in a chapter without words.
  String get currentWord =>
      tokenizedWords.isEmpty ? '' : tokenizedWords[currentWordIndex].text;

  /// How far through the current chapter the reader is (0 to 100).
  ///
  /// Showing the last word counts as finished.
  double get chapterProgress {
    final lastIndex = tokenizedWords.length - 1;
    if (lastIndex < 0) return 0;
    if (currentWordIndex >= lastIndex) return 100;
    return currentWordIndex / lastIndex * 100;
  }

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
    TextDirection? textDirection,
    String? storageKey,
    int? databaseBookId,
    List<TokenizedWord>? tokenizedWords,
  }) {
    return EpubReaderState(
      book: book ?? this.book,
      currentChapterIndex: currentChapterIndex ?? this.currentChapterIndex,
      currentWordIndex: currentWordIndex ?? this.currentWordIndex,
      isReading: isReading ?? this.isReading,
      textDirection: textDirection ?? this.textDirection,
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
  final _parser = EpubParserService();

  late final _engine = TimingEngine(
    onWord: _showWord,
    onFinished: pauseReading,
  );

  DocumentStorage get _documentStorage => ref.read(documentStorageProvider);
  AppDatabase get _db => ref.read(databaseProvider);

  @override
  EpubReaderState build() {
    ref.onDispose(_engine.stop);

    // Listening, not watching: a rebuild would close the open book.
    ref.listen(settingsControllerProvider, fireImmediately: true, (_, next) {
      _engine
        ..wpm = next.defaultWpm
        ..pauses = next.pauses;
    });

    return const EpubReaderState(
      book: null,
      currentChapterIndex: 0,
      currentWordIndex: 0,
      isReading: false,
    );
  }

  /// Load a book and prepare it for reading.
  ///
  /// [storageKey] is the key under which the EPUB bytes are stored in
  /// [DocumentStorage]; it is required for lazy chapter content loading.
  /// [databaseBookId] is the actual database row ID used for progress
  /// and bookmarks.
  Future<void> loadBook(
    EpubBook book, {
    String? storageKey,
    int? databaseBookId,
  }) async {
    // Start from a clean state: positions left over from the previously opened
    // book must not leak into this one.
    _engine.stop();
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
        : await _db.getProgress(databaseBookId);

    // Meanwhile the provider may have been disposed, after which writing to
    // `state` throws, or another book may have been opened.
    if (!ref.mounted || state.book != book) return;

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
      if (!book.chapters[i].isCover) return i;
    }
    return from;
  }

  /// Loads a chapter and shows its word at [initialWordIndex].
  Future<void> _loadChapter(int chapterIndex, {int? initialWordIndex}) async {
    final book = state.book;
    if (book == null || chapterIndex >= book.chapters.length) return;

    final text = htmlToText(await _readChapter(book.chapters[chapterIndex]));

    // As in loadBook.
    if (!ref.mounted || state.book != book) return;

    final language =
        LanguageDetector.detect(text, declared: book.language);
    final tokens = WordTokenizer.tokenize(text, language);

    // Playback may have been started again while the chapter was loading.
    _engine.stop();
    state = state.copyWith(
      isReading: false,
      currentChapterIndex: chapterIndex,
      currentWordIndex:
          tokens.isEmpty ? 0 : (initialWordIndex ?? 0).clamp(0, tokens.length - 1),
      textDirection: language.direction,
      tokenizedWords: tokens,
    );
  }

  /// The HTML of a chapter, or an empty string if it cannot be read: the rest
  /// of the book may still be fine.
  Future<String> _readChapter(EpubChapter chapter) async {
    if (chapter.htmlContent case final html?) return html;

    final key = state.storageKey;
    if (key == null || chapter.contentFileName.isEmpty) return '';
    try {
      final bytes = await _documentStorage.loadDocument(key);
      if (bytes == null) return '';
      return await _parser.loadChapterContent(bytes, chapter.contentFileName) ??
          '';
    } catch (e) {
      developer.log(
        'Could not load ${chapter.contentFileName}',
        name: 'EpubReaderController',
        error: e,
      );
      return '';
    }
  }

  /// Plays the current chapter from the current word.
  void startReading() {
    if (state.tokenizedWords.isEmpty) return;
    _engine.start(state.tokenizedWords, from: state.currentWordIndex);
  }

  void _showWord(int index) {
    state = state.copyWith(currentWordIndex: index, isReading: true);
    // Limits what is lost if the app is killed.
    if (index % 10 == 0) _saveProgress();
  }

  /// Pause reading.
  Future<void> pauseReading() async {
    _engine.stop();
    state = state.copyWith(isReading: false);
    await _saveProgress();
  }

  /// Jump to a chapter, at [wordIndex] if given.
  Future<void> seekToChapter(int chapterIndex, {int wordIndex = 0}) async {
    if (chapterIndex < 0 || chapterIndex >= (state.book?.chapters.length ?? 0)) {
      return;
    }
    
    // Pause current reading if active
    if (state.isReading) {
      await pauseReading();
    }
    
    // Load the new chapter
    await _loadChapter(chapterIndex, initialWordIndex: wordIndex);
    
    if (!ref.mounted) return;
    await _saveProgress();
  }

  /// Pauses at a word of the current chapter.
  Future<void> seekToWord(int wordIndex) async {
    if (wordIndex < 0 || wordIndex >= state.tokenizedWords.length) return;

    _engine.stop();
    state = state.copyWith(currentWordIndex: wordIndex, isReading: false);
    await _saveProgress();
  }

  /// Goes to the start of the current sentence, or from there to the start of
  /// the one before.
  Future<void> previousSentence() async {
    var index = state.currentWordIndex - 1;
    while (index > 0 && !state.tokenizedWords[index].isSentenceStart) {
      index--;
    }
    await seekToWord(index);
  }

  /// Goes to the start of the next sentence, or to the last word if this is the
  /// last sentence of the chapter.
  Future<void> nextSentence() async {
    final lastIndex = state.tokenizedWords.length - 1;
    var index = state.currentWordIndex + 1;
    while (index < lastIndex && !state.tokenizedWords[index].isSentenceStart) {
      index++;
    }
    await seekToWord(index);
  }

  /// Go to the next chapter, if there is one.
  Future<void> nextChapter() => _goTo(state.nextChapterIndex);

  /// Go to the previous chapter, if there is one.
  Future<void> previousChapter() => _goTo(state.previousChapterIndex);

  Future<void> _goTo(int? chapterIndex) async {
    if (chapterIndex != null) await seekToChapter(chapterIndex);
  }

  /// Saves the current position. Books that are not in the library have none.
  Future<void> _saveProgress() async {
    final bookId = state.databaseBookId;
    if (state.book == null || bookId == null) return;

    await _db.saveProgress(
      ReadingProgressCompanion.insert(
        bookId: bookId,
        chapterIndex: Value(state.currentChapterIndex),
        wordIndex: Value(state.currentWordIndex),
        updatedAt: Value(DateTime.now()),
        percent: Value(state.bookProgress),
      ),
    );
  }
}

/// Provider for the EPUB reader controller.
final epubReaderControllerProvider =
    NotifierProvider<EpubReaderController, EpubReaderState>(
        EpubReaderController.new);
