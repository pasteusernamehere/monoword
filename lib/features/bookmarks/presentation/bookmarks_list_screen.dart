import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/utilities/date_formatter.dart';
import '../../../core/storage/database.dart' show Bookmark;
import '../application/bookmark_controller.dart';

/// Screen displaying all bookmarks for a book, newest first.
///
/// Pops with the bookmark the user taps.
class BookmarksListScreen extends ConsumerStatefulWidget {
  const BookmarksListScreen({super.key, required this.bookId});

  final int bookId;

  @override
  ConsumerState<BookmarksListScreen> createState() =>
      _BookmarksListScreenState();
}

class _BookmarksListScreenState extends ConsumerState<BookmarksListScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(
      () => ref.read(bookmarkControllerProvider.notifier).load(widget.bookId),
    );
  }

  @override
  Widget build(BuildContext context) {
    // The list may still hold the bookmarks of the book opened before.
    final bookmarks = [
      for (final bookmark in ref.watch(bookmarkControllerProvider))
        if (bookmark.bookId == widget.bookId) bookmark,
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('Bookmarks')),
      body: bookmarks.isEmpty
          ? _buildEmptyState(context)
          : _buildBookmarksList(bookmarks),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.bookmark_border, size: 64, color: Theme.of(context).colorScheme.onSurfaceVariant),
          const SizedBox(height: 16),
          Text(
            'No bookmarks yet',
            style: Theme.of(context).textTheme.titleLarge
                ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: 8),
          Text(
            'Bookmark positions while reading to save them here',
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildBookmarksList(List<Bookmark> bookmarks) {
    return ListView.builder(
      itemCount: bookmarks.length,
      itemBuilder: (context, index) {
        final bookmark = bookmarks[index];
        return _BookmarkCard(
          bookmark: bookmark,
          onTap: () => context.pop(bookmark),
          onDelete: () => ref
              .read(bookmarkControllerProvider.notifier)
              .deleteBookmark(bookmark.id),
        );
      },
    );
  }
}

/// Card widget displaying a single bookmark.
class _BookmarkCard extends StatelessWidget {
  const _BookmarkCard({
    required this.bookmark,
    required this.onTap,
    required this.onDelete,
  });

  final Bookmark bookmark;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: ListTile(
        leading: Icon(Icons.bookmark, color: Theme.of(context).colorScheme.primary),
        title: Text(
          'Chapter ${bookmark.chapterIndex + 1}, Word ${bookmark.wordIndex}',
          style: Theme.of(context).textTheme.titleSmall,
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (bookmark.description != null &&
                bookmark.description!.isNotEmpty)
              Text(
                bookmark.description!,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            const SizedBox(height: 4),
            Text(
              DateFormatter.formatTimestamp(bookmark.createdAt),
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
            ),
          ],
        ),
        trailing: IconButton(
          icon: const Icon(Icons.delete_outline),
          onPressed: onDelete,
          tooltip: 'Delete bookmark',
        ),
        onTap: onTap,
      ),
    );
  }
}
