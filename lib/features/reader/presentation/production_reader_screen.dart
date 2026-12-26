import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../core/platform/providers.dart';
import '../../../core/storage/database_provider.dart';
import '../../bookmarks/application/bookmark_controller.dart';
import '../../epub_import/application/epub_parser_service.dart';
import '../../settings/application/settings_controller.dart';
import '../application/epub_reader_controller.dart';
import 'orp_word_display.dart';
import 'playback_controls.dart';

/// Production RSVP reader screen that uses the EpubReaderController.
///
/// This screen displays EPUB content in RSVP mode with ORP (Optimal Recognition Point) highlighting.
class RsvpReaderScreen extends ConsumerStatefulWidget {
  const RsvpReaderScreen({super.key, required this.bookId});

  final String bookId;

  @override
  ConsumerState<RsvpReaderScreen> createState() => _RsvpReaderScreenState();
}

class _RsvpReaderScreenState extends ConsumerState<RsvpReaderScreen> {
  @override
  void initState() {
    super.initState();
    // Load the book when screen initializes
    Future.microtask(() async {
      final db = ref.read(databaseProvider);
      final storage = ref.read(documentStorageProvider);
      final controller = ref.read(epubReaderControllerProvider.notifier);
      
      try {
        // Get book from database
        final bookIdInt = int.tryParse(widget.bookId);
        if (bookIdInt == null) return;
        
        final bookData = await db.getBook(bookIdInt);
        if (bookData == null) return;
        
        // Load the EPUB bytes from storage
        final epubBytes = await storage.loadDocument(bookData.storageKey);
        if (epubBytes == null) {
          // ignore: avoid_print
          print('Error: Could not load EPUB file for book ${bookData.title}');
          return;
        }
        
        // Parse the EPUB
        final parser = EpubParserService();
        final epubBook = await parser.parse(epubBytes);
        
        // Load the book into the controller with its storage key so
        // lazy chapter loading can find the EPUB bytes, and with the
        // real database ID for progress/bookmark/session tracking.
        await controller.loadBook(
          epubBook,
          storageKey: bookData.storageKey,
          databaseBookId: bookData.id,
        );
        
      } catch (e) {
        // ignore: avoid_print
        print('Error loading book: $e');
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsControllerProvider);
    final readerState = ref.watch(epubReaderControllerProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(readerState.book?.title ?? 'Reader'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            // Navigate back to the library
            context.go('/');
          },
          tooltip: 'Back to Library',
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.bookmark_add),
            onPressed: () async {
              if (readerState.book == null) return;

              // Use the real database book ID when available.
              final bookId =
                  readerState.databaseBookId ??
                  readerState.book!.title.hashCode;

              await ref
                  .read(bookmarkControllerProvider.notifier)
                  .addBookmark(
                    bookId: bookId,
                    chapterIndex: readerState.currentChapterIndex,
                    wordIndex: readerState.currentWordIndex,
                    description:
                        'Bookmark at word ${readerState.currentWordIndex}',
                  );

              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Bookmark created')),
                );
              }
            },
            tooltip: 'Add Bookmark',
          ),
          IconButton(
            icon: const Icon(Icons.bookmarks),
            onPressed: () {
              // Navigate to the bookmarks list screen for this book.
              context.push('/bookmarks/${widget.bookId}');
            },
            tooltip: 'View Bookmarks',
          ),
        ],
      ),
      body: Column(
        children: [
          // Chapter navigation bar
          if (readerState.book != null && readerState.book!.chapters.isNotEmpty)
            _buildChapterNavigation(readerState),
          
          Expanded(
            child: Center(
              child: OrpWordDisplay(
                word: _getCurrentWord(readerState),
                fontSize: settings.fontSize,
                showOrpHighlight: settings.orpHighlightingEnabled,
              ),
            ),
          ),
          PlaybackControls(
            isPlaying: readerState.isReading,
            wpm: settings.defaultWpm,
            onPlayPause: () {
              final controller = ref.read(
                epubReaderControllerProvider.notifier,
              );
              if (readerState.isReading) {
                controller.pauseReading();
              } else {
                controller.startReading();
              }
            },
            onWpmChanged: (wpm) {
              // Update both the persisted setting and the live timing engine.
              ref
                  .read(settingsControllerProvider.notifier)
                  .setDefaultWpm(wpm.round());
              ref.read(epubReaderControllerProvider.notifier).setWpm(wpm.round());
            },
          ),
        ],
      ),
    );
  }

  String _getCurrentWord(EpubReaderState state) {
    if (state.tokenizedWords.isEmpty) return '';
    
    // Use the tokenized words from state (matches timing engine's word list)
    if (state.currentWordIndex >= state.tokenizedWords.length) return '';
    
    return state.tokenizedWords[state.currentWordIndex].text;
  }

  /// Build chapter navigation bar with previous/next buttons and chapter indicator.
  Widget _buildChapterNavigation(EpubReaderState readerState) {
    final book = readerState.book!;
    final currentChapter = readerState.currentChapterIndex;
    final totalChapters = book.chapters.length;
    
    if (totalChapters == 0) return const SizedBox.shrink();
    
    final chapterTitle = book.chapters[currentChapter].title ?? 'Chapter ${currentChapter + 1}';
    
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
        border: Border(
          bottom: BorderSide(
            color: Theme.of(context).dividerColor.withValues(alpha: 0.2),
          ),
        ),
      ),
      child: Row(
        children: [
          // Previous chapter button
          IconButton(
            icon: const Icon(Icons.skip_previous),
            onPressed: currentChapter > 0
                ? () {
                    ref.read(epubReaderControllerProvider.notifier).previousChapter();
                  }
                : null,
            tooltip: 'Previous chapter',
          ),
          
          // Chapter indicator
          Expanded(
            child: Text(
              '${currentChapter + 1} / $totalChapters: $chapterTitle',
              style: Theme.of(context).textTheme.bodyMedium,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          
          // Next chapter button
          IconButton(
            icon: const Icon(Icons.skip_next),
            onPressed: currentChapter < totalChapters - 1
                ? () {
                    ref.read(epubReaderControllerProvider.notifier).nextChapter();
                  }
                : null,
            tooltip: 'Next chapter',
          ),
        ],
      ),
    );
  }
}
