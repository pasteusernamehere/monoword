import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/l10n.dart';
import '../application/library_controller.dart';

/// Card widget displaying a book in the library grid.
class BookCard extends ConsumerWidget {
  const BookCard({super.key, required this.book, required this.onTap});

  final LibraryBook book;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        onLongPress: () => _showOptions(context, ref),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Container(
                color: Theme.of(context).colorScheme.primaryContainer,
                child: _buildCover(context),
              ),
            ),

            if (book.progressPercent case final percent?)
              LinearProgressIndicator(
                value: percent / 100,
                semanticsLabel: l10n.readingProgress,
              ),

            // Takes the height it needs; the cover gets the rest.
            Padding(
              padding: const EdgeInsets.all(6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.bookTitle(book.title),
                    style: Theme.of(context).textTheme.titleSmall,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    book.author ?? l10n.unknownAuthor,
                    style: Theme.of(context).textTheme.bodySmall,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCover(BuildContext context) {
    final placeholder = Center(
      child: Icon(
        Icons.menu_book,
        size: 48,
        color: Theme.of(context).colorScheme.onPrimaryContainer,
      ),
    );
    final cover = book.coverImageBytes;
    if (cover == null || cover.isEmpty) return placeholder;

    return Image.memory(
      cover,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => placeholder,
    );
  }

  Future<void> _showOptions(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final remove = await showModalBottomSheet<bool>(
      context: context,
      builder: (context) => SafeArea(
        child: ListTile(
          leading: const Icon(Icons.delete),
          title: Text(l10n.removeFromLibrary),
          onTap: () => Navigator.of(context).pop(true),
        ),
      ),
    );
    if (remove != true || !context.mounted) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.removeBook),
        content: Text(
          l10n.removeBookQuestion(l10n.bookTitle(book.title)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.remove),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ref.read(libraryControllerProvider.notifier).removeBook(book.id);
    }
  }
}
