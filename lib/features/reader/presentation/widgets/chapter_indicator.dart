import 'package:material_ui/material_ui.dart';
import '../../application/epub_reader_controller.dart';

/// Enhanced chapter indicator showing book title, chapter title, and progress percentages.
class ChapterIndicator extends StatelessWidget {
  const ChapterIndicator({
    super.key,
    required this.state,
    required this.onTap,
  });

  final EpubReaderState state;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final book = state.book;
    if (book == null || book.chapters.isEmpty) return const SizedBox.shrink();

    final currentChapter = state.currentChapterIndex;
    final chapter = book.chapters[currentChapter];
    final chapterTitle = chapter.title ?? 'Untitled Chapter ${currentChapter + 1}';

    // Calculate percentages
    final chapterProgress = _calculateChapterProgress();
    final bookProgress = _calculateBookProgress();

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.9),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Line 0: Book title with book icon (smaller, at top)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.menu_book, size: 16, color: Theme.of(context).colorScheme.onSurfaceVariant),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    book.title,
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Line 1: Chapter title with chapter icon
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.import_contacts, size: 20, color: Theme.of(context).colorScheme.onSurfaceVariant),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    chapterTitle,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),

            // Line 2: Chapter progress percentage
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.timeline, size: 16, color: Theme.of(context).colorScheme.onSurfaceVariant),
                const SizedBox(width: 6),
                Text(
                  'Chapter: ${chapterProgress.toStringAsFixed(0)}%',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ],
            ),
            const SizedBox(height: 4),

            // Line 3: Book progress percentage with trending icon
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.trending_up, size: 16, color: Theme.of(context).colorScheme.onSurfaceVariant),
                const SizedBox(width: 6),
                Text(
                  'Book: ${bookProgress.toStringAsFixed(0)}%',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  double _calculateChapterProgress() {
    if (state.tokenizedWords.isEmpty) return 0.0;
    final progress = (state.currentWordIndex / state.tokenizedWords.length) * 100;
    return progress.clamp(0.0, 100.0);
  }

  double _calculateBookProgress() {
    // Simplified calculation - assumes all chapters are roughly equal size
    // Full implementation should use controller's calculateBookProgress()
    if (state.book == null) return 0.0;

    final totalChapters = state.book!.chapters.length;
    if (totalChapters == 0) return 0.0;

    final chapterFraction = state.currentChapterIndex / totalChapters;
    final wordProgress = _calculateChapterProgress() / 100;

    return ((chapterFraction + (wordProgress / totalChapters)) * 100).clamp(0.0, 100.0);
  }
}
