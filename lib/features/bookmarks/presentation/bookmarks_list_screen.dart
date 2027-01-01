import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/utilities/date_formatter.dart';
import '../../../l10n/l10n.dart';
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
      appBar: AppBar(title: Text(context.l10n.bookmarks)),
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
            context.l10n.bookmarksEmpty,
            style: Theme.of(context).textTheme.titleLarge
                ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: 8),
          Text(
            context.l10n.bookmarksEmptyHint,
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
          context.l10n.bookmarkPosition(
            bookmark.chapterIndex + 1,
            bookmark.wordIndex,
          ),
          style: Theme.of(context).textTheme.titleSmall,
        ),
        subtitle: Text(
          DateFormatter.formatTimestamp(
            bookmark.createdAt,
            l10n: context.l10n,
            dates: MaterialLocalizations.of(context),
            use24Hours: MediaQuery.alwaysUse24HourFormatOf(context),
          ),
        ),
        trailing: IconButton(
          icon: const Icon(Icons.delete_outline),
          onPressed: onDelete,
          tooltip: context.l10n.deleteBookmark,
        ),
        onTap: onTap,
      ),
    );
  }
}
