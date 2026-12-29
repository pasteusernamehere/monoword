import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../application/bookmark_controller.dart';

/// Screen displaying all bookmarks for a book.
class BookmarksListScreen extends ConsumerStatefulWidget {
  const BookmarksListScreen({
    super.key,
    required this.bookId,
    this.onBookmarkTap,
  });

  final String bookId;
  final void Function(Bookmark)? onBookmarkTap;

  @override
  ConsumerState<BookmarksListScreen> createState() => _BookmarksListScreenState();
}

class _BookmarksListScreenState extends ConsumerState<BookmarksListScreen> {
  @override
  void initState() {
    super.initState();
    // Load bookmarks for this book when screen initializes
    Future.microtask(() async {
      final controller = ref.read(bookmarkControllerProvider.notifier);
      final bookIdInt = int.tryParse(widget.bookId);
      if (bookIdInt != null) {
        await controller.loadBookmarksForBook(bookIdInt);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final bookmarks = ref.watch(bookmarkControllerProvider);
    final controller = ref.read(bookmarkControllerProvider.notifier);

    // Filter bookmarks for this book
    final bookBookmarks = bookmarks.where((b) => b.bookId.toString() == widget.bookId).toList();

    // Sort by creation date (newest first)
    bookBookmarks.sort((a, b) => b.createdAt.compareTo(a.createdAt));

    return Scaffold(
      appBar: AppBar(title: const Text('Bookmarks')),
      body: bookBookmarks.isEmpty
          ? _buildEmptyState(context)
          : _buildBookmarksList(context, bookBookmarks, controller),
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

  Widget _buildBookmarksList(
    BuildContext context,
    List<Bookmark> bookmarks,
    BookmarkController controller,
  ) {
    return ListView.builder(
      itemCount: bookmarks.length,
      itemBuilder: (context, index) {
        final bookmark = bookmarks[index];
        return _BookmarkCard(
          bookmark: bookmark,
          onTap: () {
            // Navigate back to reader at the bookmarked position
            if (widget.onBookmarkTap != null) {
              widget.onBookmarkTap!(bookmark);
            } else {
              // Default behavior: navigate to reader with bookmark position
              context.push('/reader/${widget.bookId}?chapter=${bookmark.chapterIndex}&word=${bookmark.wordIndex}');
            }
          },
          onDelete: () => controller.deleteBookmark(bookmark.id),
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
              _formatTimestamp(bookmark.createdAt),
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

  String _formatTimestamp(DateTime timestamp) {
    final now = DateTime.now();
    final difference = now.difference(timestamp);

    if (difference.inDays == 0) {
      return 'Today at ${timestamp.hour.toString().padLeft(2, '0')}:${timestamp.minute.toString().padLeft(2, '0')}';
    } else if (difference.inDays == 1) {
      return 'Yesterday';
    } else if (difference.inDays < 7) {
      return '${difference.inDays} days ago';
    } else {
      return '${timestamp.day}/${timestamp.month}/${timestamp.year}';
    }
  }
}
