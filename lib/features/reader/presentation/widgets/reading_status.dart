import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../l10n/l10n.dart';
import '../../application/chapter_time_left.dart';
import '../../application/epub_reader_controller.dart';

/// Where the reader is in the chapter and in the book, as large as the space
/// allows. Scrolls if there is too little. A tap opens the contents.
class ReadingStatus extends ConsumerWidget {
  const ReadingStatus({super.key, required this.state, required this.onTap});

  /// From this width on, the chapter and the book are side by side.
  static const _wide = 600.0;

  /// Below this height, as on a phone on its side, everything is smaller.
  static const _low = 260.0;

  final EpubReaderState state;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final book = state.book;
    if (book == null || book.chapters.isEmpty) return const SizedBox.shrink();

    final l10n = context.l10n;
    return Material(
      // Opaque, to hide the word behind it.
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: Semantics(
        button: true,
        onTapHint: l10n.tableOfContents,
        child: InkWell(
          onTap: onTap,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth >= _wide;
              final isCompact = isWide && constraints.maxHeight < _low;
              final padding = EdgeInsets.symmetric(
                horizontal: 24,
                vertical: isCompact ? 8 : 24,
              );
              final chapter = _Progress(
                label: l10n.chapterLabel,
                percent: state.chapterProgress,
                direction: state.textDirection,
                note: _timeLeft(l10n, ref.watch(chapterTimeLeftProvider)),
                isCompact: isCompact,
              );
              final wholeBook = _Progress(
                label: l10n.bookLabel,
                percent: state.bookProgress,
                direction: state.textDirection,
                isCompact: isCompact,
              );

              return SingleChildScrollView(
                padding: padding,
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: (constraints.maxHeight - padding.vertical)
                        .clamp(0, double.infinity),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _Heading(
                        title: l10n.chapterTitle(
                          book.chapters[state.currentChapterIndex].title,
                          state.currentChapterIndex,
                        ),
                        position: l10n.contentsPosition(
                          state.currentChapterIndex + 1,
                          book.chapters.length,
                        ),
                        isCompact: isCompact,
                      ),
                      SizedBox(height: isCompact ? 4 : 24),
                      if (isWide)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(child: chapter),
                            const SizedBox(width: 32),
                            Expanded(child: wholeBook),
                          ],
                        )
                      else ...[
                        chapter,
                        const SizedBox(height: 24),
                        wholeBook,
                      ],
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  String _timeLeft(AppLocalizations l10n, Duration left) {
    if (state.tokenizedWords.isEmpty) return l10n.chapterEmpty;
    if (state.chapterProgress >= 100) return l10n.chapterFinished;
    if (left < const Duration(minutes: 1)) return l10n.chapterLastMinute;
    return l10n.chapterMinutesLeft((left.inSeconds / 60).round());
  }
}

/// The chapter and its place in the contents.
class _Heading extends StatelessWidget {
  const _Heading({
    required this.title,
    required this.position,
    required this.isCompact,
  });

  final String title;
  final String position;
  final bool isCompact;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final place = Text(
      position,
      style: theme.textTheme.bodyLarge
          ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
    );

    if (isCompact) {
      return Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: theme.textTheme.titleLarge,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 16),
          Flexible(child: place),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: theme.textTheme.headlineMedium,
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 4),
        place,
      ],
    );
  }
}

/// A percentage in large figures above a bar.
class _Progress extends StatelessWidget {
  const _Progress({
    required this.label,
    required this.percent,
    required this.direction,
    required this.isCompact,
    this.note,
  });

  final String label;

  /// 0 to 100.
  final double percent;

  /// The bar fills in the direction in which the book is read.
  final TextDirection direction;
  final bool isCompact;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final gap = SizedBox(height: isCompact ? 4 : 8);

    return MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // The figure moves to a line of its own if both do not fit.
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.end,
            spacing: 12,
            children: [
              Text(
                context.l10n.percentValue(percent / 100),
                style: isCompact
                    ? theme.textTheme.headlineMedium
                    : theme.textTheme.displayMedium,
              ),
              Padding(
                // Roughly on the same line as the figure.
                padding: EdgeInsets.only(bottom: isCompact ? 4 : 8),
                child: Text(
                  label,
                  style: isCompact
                      ? theme.textTheme.titleMedium
                      : theme.textTheme.titleLarge,
                ),
              ),
            ],
          ),
          gap,
          // The figure above says the same.
          ExcludeSemantics(
            child: Directionality(
              textDirection: direction,
              child: LinearProgressIndicator(
                value: percent / 100,
                minHeight: 12,
                borderRadius: BorderRadius.circular(6),
                color: colors.primary,
                backgroundColor: colors.onSurface.withValues(alpha: 0.15),
              ),
            ),
          ),
          if (note case final note?) ...[
            gap,
            Text(
              note,
              style: theme.textTheme.bodyLarge
                  ?.copyWith(color: colors.onSurfaceVariant),
            ),
          ],
        ],
      ),
    );
  }
}
