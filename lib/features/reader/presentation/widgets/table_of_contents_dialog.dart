import 'package:material_ui/material_ui.dart';

import '../../../../core/models/epub_book.dart';
import '../../../../l10n/l10n.dart';

/// Lists the chapters of a book; pops with the index of the tapped one.
class TableOfContentsDialog extends StatelessWidget {
  const TableOfContentsDialog({
    super.key,
    required this.chapters,
    required this.currentIndex,
  });

  final List<EpubChapter> chapters;
  final int currentIndex;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = Theme.of(context).colorScheme;

    return AlertDialog(
      title: Text(l10n.tableOfContents),
      content: SizedBox(
        width: double.maxFinite,
        child: ListView.builder(
          shrinkWrap: true,
          itemCount: chapters.length,
          itemBuilder: (context, index) {
            final isCurrent = index == currentIndex;
            return ListTile(
              title: Text(
                l10n.chapterTitle(chapters[index].title, index),
              ),
              titleTextStyle: isCurrent
                  ? Theme.of(context).textTheme.bodyLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: colors.primary,
                      )
                  : null,
              trailing: isCurrent
                  ? Icon(Icons.check_circle, color: colors.primary, size: 20)
                  : null,
              onTap: () => Navigator.of(context).pop(index),
            );
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
      ],
    );
  }
}
