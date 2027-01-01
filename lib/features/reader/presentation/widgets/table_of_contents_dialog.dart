import 'package:material_ui/material_ui.dart';

import '../../../../core/models/epub_book.dart';
import '../../../../l10n/l10n.dart';

/// Lists the chapters of a book, opened at the current one; pops with the index
/// of the tapped one.
class TableOfContentsDialog extends StatefulWidget {
  const TableOfContentsDialog({
    super.key,
    required this.chapters,
    required this.currentIndex,
  });

  final List<EpubChapter> chapters;
  final int currentIndex;

  @override
  State<TableOfContentsDialog> createState() => _TableOfContentsDialogState();
}

class _TableOfContentsDialogState extends State<TableOfContentsDialog> {
  final _currentRow = GlobalKey();

  @override
  void initState() {
    super.initState();
    // The rows have no position before the first layout.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_currentRow.currentContext case final row?) {
        Scrollable.ensureVisible(row, alignment: 0.5);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return AlertDialog(
      title: Text(l10n.tableOfContents),
      content: SizedBox(
        width: double.maxFinite,
        // Not a lazy list: titles wrap, so the place of a row is only known
        // once every row above it has been laid out.
        child: SingleChildScrollView(
          child: Column(
            children: [
              for (final (index, chapter) in widget.chapters.indexed)
                _row(context, index, chapter),
            ],
          ),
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

  Widget _row(BuildContext context, int index, EpubChapter chapter) {
    final colors = Theme.of(context).colorScheme;
    final isCurrent = index == widget.currentIndex;
    return ListTile(
      key: isCurrent ? _currentRow : null,
      title: Text(context.l10n.chapterTitle(chapter.title, index)),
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
  }
}
