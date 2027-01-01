import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router.dart';
import '../../../../core/storage/database.dart' show Bookmark;
import '../../../../l10n/l10n.dart';
import '../../../bookmarks/application/bookmark_controller.dart';
import '../../application/epub_reader_controller.dart';
import 'chapter_indicator.dart';
import 'table_of_contents_dialog.dart';

/// Everything around the word, shown while the book is paused.
class ReaderControls extends ConsumerWidget {
  const ReaderControls({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(epubReaderControllerProvider);
    final controller = ref.read(epubReaderControllerProvider.notifier);

    return ColoredBox(
      color: Theme.of(context).colorScheme.surface.withValues(alpha: 0.9),
      child: SafeArea(
        child: Column(
          children: [
            _TopBar(title: context.l10n.bookTitle(state.book?.title)),
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      ChapterIndicator(
                        state: state,
                        onTap: () => _openContents(context, ref),
                      ),
                      const SizedBox(height: 24),
                      _PlaybackButtons(state: state, controller: controller),
                    ],
                  ),
                ),
              ),
            ),
            const Divider(height: 1),
            _BottomBar(onOpenContents: () => _openContents(context, ref)),
          ],
        ),
      ),
    );
  }

  Future<void> _openContents(BuildContext context, WidgetRef ref) async {
    final controller = ref.read(epubReaderControllerProvider.notifier);
    final state = ref.read(epubReaderControllerProvider);

    final chapter = await showDialog<int>(
      context: context,
      builder: (_) => TableOfContentsDialog(
        chapters: state.book?.chapters ?? const [],
        currentIndex: state.currentChapterIndex,
      ),
    );
    if (chapter != null) await controller.seekToChapter(chapter);
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () => context.pop(),
            tooltip: context.l10n.back,
          ),
          Expanded(
            child: Text(
              title,
              style: Theme.of(context).textTheme.titleMedium,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () => context.pushNamed(RouteNames.settings),
            tooltip: context.l10n.settings,
          ),
        ],
      );
}

class _PlaybackButtons extends StatelessWidget {
  const _PlaybackButtons({required this.state, required this.controller});

  static const _wordsPerSkip = 3;

  final EpubReaderState state;
  final EpubReaderController controller;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          IconButton(
            icon: const Icon(Icons.skip_previous),
            onPressed: state.previousChapterIndex == null
                ? null
                : controller.previousChapter,
            tooltip: context.l10n.previousChapter,
            iconSize: 32,
          ),
          IconButton(
            icon: const Icon(Icons.fast_rewind),
            onPressed: () => controller.rewindWords(_wordsPerSkip),
            tooltip: context.l10n.backWords(_wordsPerSkip),
            iconSize: 32,
          ),
          FloatingActionButton(
            onPressed: controller.startReading,
            tooltip: context.l10n.play,
            child: const Icon(Icons.play_arrow, size: 32),
          ),
          IconButton(
            icon: const Icon(Icons.fast_forward),
            onPressed: () => controller.forwardWords(_wordsPerSkip),
            tooltip: context.l10n.forwardWords(_wordsPerSkip),
            iconSize: 32,
          ),
          IconButton(
            icon: const Icon(Icons.skip_next),
            onPressed:
                state.nextChapterIndex == null ? null : controller.nextChapter,
            tooltip: context.l10n.nextChapter,
            iconSize: 32,
          ),
        ],
      );
}

class _BottomBar extends ConsumerWidget {
  const _BottomBar({required this.onOpenContents});

  final VoidCallback onOpenContents;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            IconButton(
              icon: const Icon(Icons.menu_book),
              onPressed: onOpenContents,
              tooltip: context.l10n.tableOfContents,
              iconSize: 28,
            ),
            IconButton(
              icon: const Icon(Icons.bookmark_add),
              onPressed: () => _addBookmark(context, ref),
              tooltip: context.l10n.addBookmark,
              iconSize: 28,
            ),
            IconButton(
              icon: const Icon(Icons.bookmarks),
              onPressed: () => _openBookmarks(context, ref),
              tooltip: context.l10n.viewBookmarks,
              iconSize: 28,
            ),
          ],
        ),
      );

  Future<void> _addBookmark(BuildContext context, WidgetRef ref) async {
    final state = ref.read(epubReaderControllerProvider);
    final bookId = state.databaseBookId;
    if (bookId == null) return;

    await ref.read(bookmarkControllerProvider.notifier).addBookmark(
          bookId: bookId,
          chapterIndex: state.currentChapterIndex,
          wordIndex: state.currentWordIndex,
        );
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(context.l10n.bookmarkCreated),
        behavior: SnackBarBehavior.floating,
        // Keeps the bar underneath usable meanwhile.
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 96),
      ),
    );
  }

  Future<void> _openBookmarks(BuildContext context, WidgetRef ref) async {
    final controller = ref.read(epubReaderControllerProvider.notifier);
    final bookId = ref.read(epubReaderControllerProvider).databaseBookId;

    final bookmark = await context.pushNamed<Bookmark>(
      RouteNames.bookmarks,
      pathParameters: {'bookId': '$bookId'},
    );
    if (bookmark == null) return;
    await controller.seekToChapter(
      bookmark.chapterIndex,
      wordIndex: bookmark.wordIndex,
    );
  }
}
