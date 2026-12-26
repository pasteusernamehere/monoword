import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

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
        // lazy chapter loading can find the EPUB bytes.
        await controller.loadBook(epubBook, storageKey: bookData.storageKey);
        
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
    final bookmarks = ref.watch(bookmarkControllerProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(readerState.book?.title ?? 'Reader'),
        actions: [
          IconButton(
            icon: const Icon(Icons.bookmark_add),
            onPressed: () async {
              if (readerState.book == null) return;

              // TODO: Use actual book ID from database when available
              final bookId = readerState.book!.title.hashCode;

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
              // TODO: Show bookmarks list in Task 2.5
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('You have ${bookmarks.length} bookmarks'),
                ),
              );
            },
            tooltip: 'View Bookmarks',
          ),
        ],
      ),
      body: Column(
        children: [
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
              // TODO: Update timing engine WPM
              ref
                  .read(settingsControllerProvider.notifier)
                  .setDefaultWpm(wpm.round());
            },
          ),
        ],
      ),
    );
  }

  String _getCurrentWord(EpubReaderState state) {
    if (state.currentText.isEmpty) return '';

    // Split text into words and get the current one
    final words = state.currentText.split(RegExp(r'\s+'));
    if (state.currentWordIndex >= words.length) return '';

    return words[state.currentWordIndex];
  }
}
